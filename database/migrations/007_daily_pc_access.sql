-- Migration 007: Daily PC access
-- Tables for ORCA PC Agent daily access payments and offline leases

CREATE TABLE IF NOT EXISTS pc_access_leases (
    id SERIAL PRIMARY KEY,
    device_id INTEGER REFERENCES devices(id) ON DELETE CASCADE,
    lease_token TEXT NOT NULL,
    signature TEXT NOT NULL,
    key_id VARCHAR(64) NOT NULL DEFAULT 'orca-lease-2026-01',
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS pc_daily_payments (
    id SERIAL PRIMARY KEY,
    device_id INTEGER REFERENCES devices(id) ON DELETE CASCADE,
    payment_date DATE NOT NULL,
    amount DECIMAL(14,2) NOT NULL,
    status VARCHAR(32) DEFAULT 'pending',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS pc_demo_sessions (
    id SERIAL PRIMARY KEY,
    device_id INTEGER REFERENCES devices(id) ON DELETE CASCADE,
    started_at TIMESTAMPTZ NOT NULL,
    expires_at TIMESTAMPTZ NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_pc_daily_payments_device_date
    ON pc_daily_payments(device_id, payment_date);
