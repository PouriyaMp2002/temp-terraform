BEGIN;

-- Create a dedicated application role.
CREATE ROLE ecommerce_app
    NOLOGIN
    NOSUPERUSER
    NOCREATEDB
    NOCREATEROLE
    NOREPLICATION
    NOBYPASSRLS;

-- Create a separate application schema.
CREATE SCHEMA IF NOT EXISTS app AUTHORIZATION dbadmin;

-- Allow database connectivity.
GRANT CONNECT ON DATABASE ecommerce TO ecommerce_app;

-- Allow access to the application schema.
GRANT USAGE ON SCHEMA app TO ecommerce_app;

-- Grant permissions on existing application tables.
GRANT SELECT, INSERT, UPDATE, DELETE
ON ALL TABLES IN SCHEMA app
TO ecommerce_app;

-- Grant permissions on existing sequences.
GRANT USAGE, SELECT
ON ALL SEQUENCES IN SCHEMA app
TO ecommerce_app;

-- Automatically grant access to future tables
-- created by dbadmin.
ALTER DEFAULT PRIVILEGES FOR ROLE dbadmin
IN SCHEMA app
GRANT SELECT, INSERT, UPDATE, DELETE
ON TABLES TO ecommerce_app;

-- Automatically grant access to future sequences.
ALTER DEFAULT PRIVILEGES FOR ROLE dbadmin
IN SCHEMA app
GRANT USAGE, SELECT
ON SEQUENCES TO ecommerce_app;

-- Configure the application search path.
ALTER ROLE ecommerce_app SET search_path = app;

COMMIT;