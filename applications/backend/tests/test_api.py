import os

os.environ["AWS_REGION"] = "us-east-1"
os.environ["DB_SECRET_ID"] = "test-secret"
os.environ["ASSETS_BUCKET"] = "test-bucket"

os.environ["AWS_ACCESS_KEY_ID"] = "testing"
os.environ["AWS_SECRET_ACCESS_KEY"] = "testing"
os.environ["AWS_EC2_METADATA_DISABLED"] = "true"

from fastapi.testclient import TestClient
from main import app


client = TestClient(app)


def test_liveness():
    response = client.get("/api/health/live")

    assert response.status_code == 200
    assert response.json()["status"] == "alive"


def test_api_root():
    response = client.get("/api")

    assert response.status_code == 200

    assert (
        response.json()["service"]
        == "ecommerce-backend"
    )


def test_invalid_product_price():
    response = client.post(
        "/api/products",
        json={
            "name": "Keyboard",
            "price": "-10.00"
        }
    )

    assert response.status_code == 422


def test_empty_product_name():
    response = client.post(
        "/api/products",
        json={
            "name": "",
            "price": "10.00"
        }
    )

    assert response.status_code == 422


def test_invalid_image():
    response = client.put(
        "/api/products/1/image",
        content=b"not an image"
    )

    assert response.status_code == 415