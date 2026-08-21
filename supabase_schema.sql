-- ====================================================================
-- MIGRATION SCRIPT FOR EXISTING DATABASES
-- Run this block in the Supabase SQL Editor if your tables already exist.
-- ====================================================================

-- 1. Add missing columns to existing tables safely
ALTER TABLE job_history ADD COLUMN IF NOT EXISTS job_type text NOT NULL DEFAULT 'intern';
ALTER TABLE guild_config ADD COLUMN IF NOT EXISTS company_filters text[] NOT NULL DEFAULT '{}';
ALTER TABLE guild_config ADD COLUMN IF NOT EXISTS remote_only boolean;
ALTER TABLE guild_posting_channels ADD COLUMN IF NOT EXISTS job_type text NOT NULL DEFAULT 'intern';

-- 2. Populate any NULL values in existing records
UPDATE job_history SET job_type = 'intern' WHERE job_type IS NULL;
UPDATE guild_posting_channels SET job_type = 'intern' WHERE job_type IS NULL;

-- ====================================================================
-- FULL SCHEMA SETUP (Fresh Installs)
-- ====================================================================

CREATE TABLE IF NOT EXISTS job_history (
  id BIGSERIAL PRIMARY KEY,
  company TEXT NOT NULL,
  title TEXT NOT NULL,
  location TEXT NOT NULL DEFAULT '',
  link TEXT,
  posted_at_ts DOUBLE PRECISION NOT NULL DEFAULT 0,
  job_type TEXT NOT NULL DEFAULT 'intern',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (company, title, location, posted_at_ts, job_type)
);

CREATE INDEX IF NOT EXISTS idx_job_history_company ON job_history (company);

CREATE TABLE IF NOT EXISTS guild_config (
  guild_id BIGINT PRIMARY KEY,
  country_filters TEXT[] NOT NULL DEFAULT '{}',
  company_filters TEXT[] NOT NULL DEFAULT '{}',
  remote_only BOOLEAN,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS guild_posting_channels (
  id BIGSERIAL PRIMARY KEY,
  guild_id BIGINT NOT NULL REFERENCES guild_config (guild_id) ON DELETE CASCADE,
  channel_id BIGINT NOT NULL,
  job_type TEXT NOT NULL DEFAULT 'intern',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (guild_id, channel_id)
);

CREATE INDEX IF NOT EXISTS idx_guild_posting_channels_guild ON guild_posting_channels (guild_id);

-- Enable Row Level Security (RLS)
ALTER TABLE job_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE guild_config ENABLE ROW LEVEL SECURITY;
ALTER TABLE guild_posting_channels ENABLE ROW LEVEL SECURITY;

-- Service role access policies
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Allow service role full access on job_history') THEN
    CREATE POLICY "Allow service role full access on job_history" ON job_history FOR ALL USING (true) WITH CHECK (true);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Allow service role full access on guild_config') THEN
    CREATE POLICY "Allow service role full access on guild_config" ON guild_config FOR ALL USING (true) WITH CHECK (true);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE policyname = 'Allow service role full access on guild_posting_channels') THEN
    CREATE POLICY "Allow service role full access on guild_posting_channels" ON guild_posting_channels FOR ALL USING (true) WITH CHECK (true);
  END IF;
END $$;

