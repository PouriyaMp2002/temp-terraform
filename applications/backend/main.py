from contextlib import asynccontextmanager

from prometheus_client import (
    Counter,
    Histogram,
    start_http_server
)

import json
import logging
import os
import time

from decimal import Decimal
from functools import lru_cache

import boto3
import psycopg

from botocore.config import Config
from botocore.exceptions import BotoCoreError, ClientError
from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import JSONResponse, Response
from pydantic import BaseModel, Field
from psycopg.rows import dict_row
from starlette.concurrency import run_in_threadpool


logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("ecommerce")

HTTP_REQUESTS = Counter(
    "http_requests_total",
    "Total HTTP requests",
    ["method", "path", "status"]
)

HTTP_DURATION = Histogram(
    "http_request_duration_seconds",
    "HTTP request duration",
    ["method", "path"]
)


@asynccontextmanager
async def metrics_lifespan(app):
    server, thread = start_http_server(
        9091,
        addr="0.0.0.0"
    )

    try:
        yield

    finally:
        server.shutdown()
        server.server_close()
        thread.join(timeout=5)


app = FastAPI(
    title="Ecommerce Platform API",
    docs_url="/api/docs",
    openapi_url="/api/openapi.json",
    redoc_url=None,
    lifespan=metrics_lifespan
)

@app.middleware("http")
async def prometheus_middleware(request, call_next):
    started = time.perf_counter()
    status = 500

    try:
        response = await call_next(request)
        status = response.status_code

        return response

    finally:
        route = request.scope.get("route")

        path = getattr(
            route,
            "path",
            "unmatched"
        )

        HTTP_REQUESTS.labels(
            method=request.method,
            path=path,
            status=str(status)
        ).inc()

        HTTP_DURATION.labels(
            method=request.method,
            path=path
        ).observe(
            time.perf_counter() - started
        )

AWS_REGION = os.environ["AWS_REGION"]
SECRET_ID = os.environ["DB_SECRET_ID"]
BUCKET_NAME = os.environ["ASSETS_BUCKET"]

CA_FILE = os.getenv(
    "DB_SSL_CERT",
    "/certs/global-bundle.pem"
)

MAX_IMAGE_SIZE = 5 * 1024 * 1024

aws_config = Config(
    connect_timeout=3,
    read_timeout=5,
    retries={"mode": "standard", "max_attempts": 2}
)

secretsmanager = boto3.client(
    "secretsmanager",
    region_name=AWS_REGION,
    config=aws_config
)

s3 = boto3.client(
    "s3",
    region_name=AWS_REGION,
    config=aws_config
)


@lru_cache(maxsize=1)
def cached_credentials(time_bucket):
    response = secretsmanager.get_secret_value(
        SecretId=SECRET_ID
    )

    return json.loads(response["SecretString"])


def get_db_credentials():
    return cached_credentials(int(time.time() // 60))


def db_connection():
    credentials = get_db_credentials()

    return psycopg.connect(
        host=credentials["host"],
        port=credentials["port"],
        dbname=credentials["dbname"],
        user=credentials["username"],
        password=credentials["password"],
        sslmode="verify-full",
        sslrootcert=CA_FILE,
        connect_timeout=5,
        options="-c statement_timeout=5000",
        row_factory=dict_row
    )


class ProductCreate(BaseModel):
    name: str = Field(min_length=1, max_length=150)
    description: str = Field(default="", max_length=1000)

    price: Decimal = Field(
        ge=0,
        max_digits=12,
        decimal_places=2
    )


def serialize_product(product):
    return {
        "id": product["id"],
        "name": product["name"],
        "description": product["description"],
        "price": str(product["price"]),
        "image_url": (
            f"/api/products/{product['id']}/image"
            if product["image_key"] else None
        ),
        "created_at": product["created_at"]
    }


@app.exception_handler(psycopg.Error)
async def database_error(request, exc):
    logger.error("Database failure: %s", type(exc).__name__)

    return JSONResponse(
        status_code=503,
        content={"detail": "Database temporarily unavailable"}
    )


@app.exception_handler(ClientError)
@app.exception_handler(BotoCoreError)
async def aws_error(request, exc):
    logger.error("AWS service failure: %s", type(exc).__name__)

    return JSONResponse(
        status_code=503,
        content={"detail": "Storage service temporarily unavailable"}
    )


@app.get("/api/health/live")
def liveness():
    return {"status": "alive"}


@app.get("/api/health/ready")
def readiness():
    try:
        with db_connection() as conn:
            conn.execute("SELECT 1")

        return {"status": "ready"}

    except Exception as exc:
        logger.warning(
            "Readiness check failed: %s",
            type(exc).__name__
        )

        return JSONResponse(
            status_code=503,
            content={"status": "not ready"}
        )


@app.get("/")
def root():
    return {"service": "ecommerce-backend"}


@app.get("/api")
def api_root():
    return {
        "service": "ecommerce-backend",
        "status": "running"
    }


@app.get("/api/products")
def list_products():
    with db_connection() as conn:
        products = conn.execute(
            """
            SELECT *
            FROM app.products
            ORDER BY id DESC
            LIMIT 100
            """
        ).fetchall()

    return [
        serialize_product(product)
        for product in products
    ]


@app.post("/api/products", status_code=201)
def create_product(product: ProductCreate):
    with db_connection() as conn:
        result = conn.execute(
            """
            INSERT INTO app.products
                (name, description, price)
            VALUES (%s, %s, %s)
            RETURNING *
            """,
            (
                product.name,
                product.description,
                product.price
            )
        ).fetchone()

    return serialize_product(result)


def save_product_image(product_id, image, content_type):
    key = f"products/{product_id}/image"

    with db_connection() as conn:
        product = conn.execute(
            "SELECT id FROM app.products WHERE id = %s",
            (product_id,)
        ).fetchone()

        if not product:
            raise HTTPException(
                status_code=404,
                detail="Product not found"
            )

    s3.put_object(
        Bucket=BUCKET_NAME,
        Key=key,
        Body=image,
        ContentType=content_type
    )

    with db_connection() as conn:
        conn.execute(
            """
            UPDATE app.products
            SET image_key = %s
            WHERE id = %s
            """,
            (key, product_id)
        )

    return {
        "image_url": f"/api/products/{product_id}/image"
    }


@app.put("/api/products/{product_id}/image")
async def upload_product_image(
    product_id: int,
    request: Request
):
    image = bytearray()

    async for chunk in request.stream():
        image.extend(chunk)

        if len(image) > MAX_IMAGE_SIZE:
            raise HTTPException(
                status_code=413,
                detail="Maximum image size is 5 MiB"
            )

    if image.startswith(b"\x89PNG\r\n\x1a\n"):
        content_type = "image/png"

    elif image.startswith(b"\xff\xd8\xff"):
        content_type = "image/jpeg"

    else:
        raise HTTPException(
            status_code=415,
            detail="Only PNG and JPEG images are accepted"
        )

    return await run_in_threadpool(
        save_product_image,
        product_id,
        bytes(image),
        content_type
    )


@app.get("/api/products/{product_id}/image")
def get_product_image(product_id: int):
    with db_connection() as conn:
        product = conn.execute(
            """
            SELECT image_key
            FROM app.products
            WHERE id = %s
            """,
            (product_id,)
        ).fetchone()

    if not product or not product["image_key"]:
        raise HTTPException(
            status_code=404,
            detail="Product image not found"
        )

    result = s3.get_object(
        Bucket=BUCKET_NAME,
        Key=product["image_key"]
    )

    body = result["Body"]

    try:
        image = body.read(MAX_IMAGE_SIZE + 1)
    finally:
        body.close()

    if len(image) > MAX_IMAGE_SIZE:
        raise HTTPException(
            status_code=502,
            detail="Stored image exceeds size limit"
        )

    content_type = result.get(
        "ContentType",
        "application/octet-stream"
    )

    if content_type not in {"image/png", "image/jpeg"}:
        raise HTTPException(
            status_code=415,
            detail="Unsupported stored image type"
        )

    return Response(
        content=image,
        media_type=content_type,
        headers={
            "X-Content-Type-Options": "nosniff",
            "Cache-Control": "no-store"
        }
    )