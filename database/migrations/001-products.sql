BEGIN;

CREATE TABLE IF NOT EXISTS app.products (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    price NUMERIC(12, 2) NOT NULL CHECK (price >= 0),
    image_key TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

GRANT SELECT, INSERT, UPDATE, DELETE
ON app.products TO ecommerce_app;

GRANT USAGE, SELECT
ON SEQUENCE app.products_id_seq TO ecommerce_app;

COMMIT;