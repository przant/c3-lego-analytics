-- Create read-only user for analytics
-- This runs LAST after tables, data, and indexes are all loaded
-- Follows least-privilege principle - algorithms only need SELECT

-- Set up connection parameters
\set ON_ERROR_STOP on

-- Create read-only role if it doesn't exist
-- PostgreSQL doesn't support IF NOT EXISTS for CREATE ROLE
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'lego_reader') THEN
        CREATE ROLE lego_reader WITH LOGIN PASSWORD 'read_only_demo_2024';
        RAISE NOTICE 'Created role: lego_reader';
    ELSE
        RAISE NOTICE 'Role lego_reader already exists, skipping creation';
    END IF;
END
$$;

-- Grant permissions to read-only user
-- Using dynamic SQL because GRANT CONNECT requires explicit database name
DO $$
BEGIN
    EXECUTE 'GRANT CONNECT ON DATABASE ' || current_database() || ' TO lego_reader';
    RAISE NOTICE 'Granted CONNECT on database % to lego_reader', current_database();
END
$$;

GRANT USAGE ON SCHEMA public TO lego_reader;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO lego_reader;

-- Verify the user was created and has permissions
SELECT 
    'lego_reader user configured' as status,
    (SELECT COUNT(*) FROM pg_tables WHERE schemaname = 'public') as tables_count,
    'SELECT-only privileges granted' as privileges;
