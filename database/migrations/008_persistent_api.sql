-- Migration 008: persistent API fields and account lifecycle support

ALTER TABLE users ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ;
ALTER TABLE devices ADD COLUMN IF NOT EXISTS public_key TEXT;
CREATE UNIQUE INDEX IF NOT EXISTS idx_users_phone_unique ON users(phone);

ALTER TABLE payments
    ADD COLUMN IF NOT EXISTS currency VARCHAR(8) NOT NULL DEFAULT 'TZS',
    ADD COLUMN IF NOT EXISTS order_tracking_id VARCHAR(128),
    ADD COLUMN IF NOT EXISTS redirect_url TEXT,
    ADD COLUMN IF NOT EXISTS provider_status TEXT,
    ADD COLUMN IF NOT EXISTS confirmation_code VARCHAR(128),
    ADD COLUMN IF NOT EXISTS balance_applied BOOLEAN NOT NULL DEFAULT FALSE;

CREATE UNIQUE INDEX IF NOT EXISTS idx_payments_order_tracking
    ON payments(order_tracking_id)
    WHERE order_tracking_id IS NOT NULL;

ALTER TABLE payments DROP CONSTRAINT IF EXISTS payments_status_check;
ALTER TABLE payments ADD CONSTRAINT payments_status_check
    CHECK (status IN ('pending', 'confirmed', 'completed', 'reversed', 'failed', 'rejected'));

CREATE TABLE IF NOT EXISTS agent_payments (
    id UUID PRIMARY KEY,
    device_id VARCHAR(64) NOT NULL,
    amount DECIMAL(14,2) NOT NULL CHECK (amount >= 0),
    status VARCHAR(32) NOT NULL DEFAULT 'pending',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_agent_payments_device_created
    ON agent_payments(device_id, created_at DESC);
