-- ============================================================
--  SmartCane Supabase Database Schema
-- ============================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ─── PROFILES ──────────────────────────────────────────────
CREATE TABLE profiles (
  id           UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name    TEXT NOT NULL DEFAULT '',
  role         TEXT NOT NULL DEFAULT 'caregiver', -- 'blind_user' | 'caregiver'
  avatar_url   TEXT,
  phone        TEXT,
  device_id    TEXT UNIQUE,
  created_at   TIMESTAMPTZ DEFAULT NOW(),
  updated_at   TIMESTAMPTZ DEFAULT NOW()
);

-- ─── CANE DATA (Live sensor data) ──────────────────────────
CREATE TABLE cane_data (
  id               UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id          UUID REFERENCES profiles(id) ON DELETE CASCADE,
  latitude         DOUBLE PRECISION DEFAULT 0,
  longitude        DOUBLE PRECISION DEFAULT 0,
  steps            INTEGER DEFAULT 0,
  battery          INTEGER DEFAULT 0,
  sos              BOOLEAN DEFAULT FALSE,
  fall             BOOLEAN DEFAULT FALSE,
  detected_object  TEXT DEFAULT '',
  front_obstacle   BOOLEAN DEFAULT FALSE,
  left_obstacle    BOOLEAN DEFAULT FALSE,
  right_obstacle   BOOLEAN DEFAULT FALSE,
  front_distance   DOUBLE PRECISION DEFAULT 0,
  left_distance    DOUBLE PRECISION DEFAULT 0,
  right_distance   DOUBLE PRECISION DEFAULT 0,
  is_online        BOOLEAN DEFAULT FALSE,
  updated_at       TIMESTAMPTZ DEFAULT NOW()
);

-- ─── ALERTS ────────────────────────────────────────────────
CREATE TABLE alerts (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id     UUID REFERENCES profiles(id) ON DELETE CASCADE,
  type        TEXT NOT NULL, -- 'sos' | 'fall' | 'obstacle' | 'battery' | 'object'
  title       TEXT NOT NULL,
  message     TEXT NOT NULL,
  latitude    DOUBLE PRECISION,
  longitude   DOUBLE PRECISION,
  severity    TEXT DEFAULT 'info', -- 'critical' | 'warning' | 'info'
  is_read     BOOLEAN DEFAULT FALSE,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── LOCATION HISTORY ──────────────────────────────────────
CREATE TABLE location_history (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id      UUID REFERENCES profiles(id) ON DELETE CASCADE,
  latitude     DOUBLE PRECISION NOT NULL,
  longitude    DOUBLE PRECISION NOT NULL,
  recorded_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── STEP HISTORY (Daily summary) ──────────────────────────
CREATE TABLE step_history (
  id       UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id  UUID REFERENCES profiles(id) ON DELETE CASCADE,
  date     DATE DEFAULT CURRENT_DATE,
  steps    INTEGER DEFAULT 0,
  distance DOUBLE PRECISION DEFAULT 0, -- in km
  UNIQUE(user_id, date)
);

-- ─── OBJECT DETECTION LOG ──────────────────────────────────
CREATE TABLE detection_log (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id      UUID REFERENCES profiles(id) ON DELETE CASCADE,
  object_type  TEXT NOT NULL, -- Person, Car, Bus, Dog, Door, Stairs
  confidence   DOUBLE PRECISION DEFAULT 0,
  detected_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ─── EMERGENCY CONTACTS ────────────────────────────────────
CREATE TABLE emergency_contacts (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id    UUID REFERENCES profiles(id) ON DELETE CASCADE,
  name       TEXT NOT NULL,
  phone      TEXT NOT NULL,
  relation   TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ─── CAREGIVER PUSH TOKENS ─────────────────────────────────
CREATE TABLE caregiver_tokens (
  id         UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id    UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  fcm_token  TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(user_id)
);
-- ─── CAREGIVER-BLIND USER LINKS ────────────────────────────────
CREATE TABLE caregiver_blind_users (
  id           UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  caregiver_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  blind_user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  created_at   TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(caregiver_id, blind_user_id)
);
-- ============================================================
-- ROW LEVEL SECURITY
-- ============================================================

ALTER TABLE profiles           ENABLE ROW LEVEL SECURITY;
ALTER TABLE cane_data          ENABLE ROW LEVEL SECURITY;
ALTER TABLE alerts             ENABLE ROW LEVEL SECURITY;
ALTER TABLE location_history   ENABLE ROW LEVEL SECURITY;
ALTER TABLE step_history       ENABLE ROW LEVEL SECURITY;
ALTER TABLE detection_log      ENABLE ROW LEVEL SECURITY;
ALTER TABLE emergency_contacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE caregiver_tokens   ENABLE ROW LEVEL SECURITY;
ALTER TABLE caregiver_blind_users ENABLE ROW LEVEL SECURITY;

-- Profiles: users can read/update their own
CREATE POLICY "users_own_profile" ON profiles
  FOR ALL USING (auth.uid() = id);

-- Cane data: user can access their own
CREATE POLICY "users_own_cane_data" ON cane_data
  FOR ALL USING (auth.uid() = user_id);

-- Alerts: user can access their own
CREATE POLICY "users_own_alerts" ON alerts
  FOR ALL USING (auth.uid() = user_id);

-- Location history: user can access their own
CREATE POLICY "users_own_location" ON location_history
  FOR ALL USING (auth.uid() = user_id);

-- Step history: user can access their own
CREATE POLICY "users_own_steps" ON step_history
  FOR ALL USING (auth.uid() = user_id);

-- Detection log: user can access their own
CREATE POLICY "users_own_detections" ON detection_log
  FOR ALL USING (auth.uid() = user_id);

-- Emergency contacts: user can access their own
CREATE POLICY "users_own_contacts" ON emergency_contacts
  FOR ALL USING (auth.uid() = user_id);

-- Caregiver tokens: user can access their own
CREATE POLICY "users_own_tokens" ON caregiver_tokens
  FOR ALL USING (auth.uid() = user_id);

-- Caregiver-blind users: caregivers can access their linked blind users
CREATE POLICY "caregivers_own_links" ON caregiver_blind_users
  FOR ALL USING (auth.uid() = caregiver_id);

-- ============================================================
-- REALTIME (enable for live updates)
-- ============================================================

ALTER PUBLICATION supabase_realtime ADD TABLE cane_data;
ALTER PUBLICATION supabase_realtime ADD TABLE alerts;
ALTER PUBLICATION supabase_realtime ADD TABLE location_history;

-- ============================================================
-- SAMPLE DATA (for testing/demo)
-- ============================================================

-- Create two auth users first in Supabase Auth console, then:

-- Insert caregiver profile
-- INSERT INTO profiles (id, full_name, role, phone)
-- VALUES ('CAREGIVER-UUID', 'John Caregiver', 'caregiver', '+94771234567');

-- Insert blind user profile
-- INSERT INTO profiles (id, full_name, role, phone, device_id)
-- VALUES ('BLIND-USER-UUID', 'Ahmed Silva', 'blind_user', '+94779876543', 'ESP32-001');

-- Link caregiver to blind user
-- INSERT INTO caregiver_blind_users (caregiver_id, blind_user_id)
-- VALUES ('CAREGIVER-UUID', 'BLIND-USER-UUID');

-- Insert sample cane data
-- INSERT INTO cane_data (user_id, latitude, longitude, steps, battery, is_online)
-- VALUES ('BLIND-USER-UUID', 7.208, 79.835, 3245, 78, true);

-- ============================================================
-- FUNCTIONS & TRIGGERS
-- ============================================================

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION update_timestamp()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_profiles_timestamp
  BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE PROCEDURE update_timestamp();

CREATE TRIGGER update_cane_data_timestamp
  BEFORE UPDATE ON cane_data
  FOR EACH ROW EXECUTE PROCEDURE update_timestamp();

CREATE TRIGGER update_caregiver_tokens_timestamp
  BEFORE UPDATE ON caregiver_tokens
  FOR EACH ROW EXECUTE PROCEDURE update_timestamp();

-- Auto-create profile on signup
CREATE OR REPLACE FUNCTION handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, full_name)
  VALUES (NEW.id, COALESCE(NEW.raw_user_meta_data->>'full_name', ''));
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE handle_new_user();
