-- Migration 003: Admin indexes
-- Additional indexes for admin dashboard queries

CREATE INDEX IF NOT EXISTS idx_admin_summary_devices ON devices(status);
CREATE INDEX IF NOT EXISTS idx_admin_summary_loans ON loans(status);
CREATE INDEX IF NOT EXISTS idx_admin_summary_payments ON payments(status, created_at);
