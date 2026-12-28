-- Canonical PostgreSQL schema entry point.
-- Run from the database directory with psql, or apply the migration files in order.
\i migrations/001_initial_schema.sql
\i migrations/002_identity_documents.sql
\i migrations/003_admin_indexes.sql
\i migrations/007_daily_pc_access.sql
\i migrations/008_persistent_api.sql
