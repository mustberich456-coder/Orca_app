-- Migration 002: Identity documents
-- Secure storage of customer identity documents (NIDA / Voter ID)

CREATE TABLE IF NOT EXISTS identity_documents (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id) ON DELETE CASCADE,
    identity_type VARCHAR(32) NOT NULL CHECK (identity_type IN ('nida', 'voter')),
    identity_number TEXT NOT NULL,
    identity_number_masked TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_identity_documents_user ON identity_documents(user_id);
