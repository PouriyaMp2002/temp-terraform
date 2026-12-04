FROM python:3.13-alpine3.24

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

RUN apk upgrade --no-cache

WORKDIR /app

RUN addgroup -g 10001 appgroup \
    && adduser -D -H \
       -u 10001 \
       -G appgroup appuser

COPY requirements.txt .

RUN pip install --no-cache-dir -r requirements.txt \
    && pip check \
    && python -c "import psycopg, boto3, fastapi, uvicorn"

COPY main.py .

USER 10001:10001

EXPOSE 8080 9091

CMD ["uvicorn", "main:app", \
     "--host", "0.0.0.0", \
     "--port", "8080"]