DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'rentease_app') THEN
    CREATE ROLE rentease_app WITH LOGIN PASSWORD 'rentease_app_dev_password' NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS;
  END IF;
END
$$;

SELECT 'CREATE DATABASE rentease_test OWNER rails'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'rentease_test')\gexec
