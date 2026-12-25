# ORCA Database Schema

This directory contains SQL migration files for the ORCA backend database.

## Migrations

| File | Description |
|------|-------------|
| `001_initial_schema.sql` | Core tables: users, devices, loans, payments |
| `002_identity_documents.sql` | Identity document storage (NIDA/Voter ID) |
| `003_admin_indexes.sql` | Indexes for admin queries |
| `007_daily_pc_access.sql` | PC agent daily access / lease support |

## Running Migrations

Apply migrations in order against your PostgreSQL database:

```bash
psql -U orca -d orca -f database/migrations/001_initial_schema.sql
psql -U orca -d orca -f database/migrations/002_identity_documents.sql
psql -U orca -d orca -f database/migrations/003_admin_indexes.sql
psql -U orca -d orca -f database/migrations/007_daily_pc_access.sql
```

## 007_daily_pc_access.sql

This migration adds the tables required by the ORCA PC Agent for
daily access payments and offline lease verification:

- `pc_access_leases` - signed offline leases (Ed25519)
- `pc_daily_payments` - per-day payment records
- `pc_demo_sessions` - 10-minute demo sessions

Apply this only after the PC Agent backend integration is ready.
