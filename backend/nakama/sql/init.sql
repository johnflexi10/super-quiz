-- Complemento de auditoria e analytics para SUPER QUIZ no PostgreSQL
CREATE SCHEMA IF NOT EXISTS super_quiz;

CREATE TABLE IF NOT EXISTS super_quiz.audit_matches (
    match_id TEXT PRIMARY KEY,
    room_code VARCHAR(8) NOT NULL,
    mode VARCHAR(24) NOT NULL,
    player_count INTEGER NOT NULL,
    winner_user_id TEXT,
    finished_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
