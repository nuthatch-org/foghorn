-- Latency against the peers answering the same probe: the one sub-score that separates competent
-- operators, since the others are pass rates that any well-run indexer saturates.
ALTER TABLE indexer_score ADD COLUMN IF NOT EXISTS latency_score DOUBLE PRECISION;
ALTER TABLE indexer_score ADD COLUMN IF NOT EXISTS latency_ratio DOUBLE PRECISION;
