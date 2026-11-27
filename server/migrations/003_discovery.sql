CREATE TABLE user_availability (
  user_id uuid PRIMARY KEY REFERENCES app_users(id) ON DELETE CASCADE,
  mode text NOT NULL CHECK (mode IN ('available', 'invisible', 'paused')),
  pause_until timestamptz,
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT user_availability_pause_consistency CHECK (
    (mode = 'paused' AND pause_until IS NOT NULL)
    OR (mode <> 'paused' AND pause_until IS NULL)
  )
);

CREATE TABLE discovery_history (
  viewer_id uuid NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  discovered_user_id uuid NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  discovered_on date NOT NULL DEFAULT CURRENT_DATE,
  PRIMARY KEY (viewer_id, discovered_user_id, discovered_on),
  CONSTRAINT discovery_history_not_self CHECK (viewer_id <> discovered_user_id)
);

CREATE INDEX discovery_history_viewer_day_idx
  ON discovery_history (viewer_id, discovered_on DESC);

CREATE TABLE discovery_anomaly_flags (
  id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id uuid NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  reason text NOT NULL CHECK (reason IN ('impossible_speed')),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX discovery_anomaly_flags_user_date_idx
  ON discovery_anomaly_flags (user_id, created_at DESC);

CREATE TABLE user_blocks (
  blocker_id uuid NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  blocked_id uuid NOT NULL REFERENCES app_users(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (blocker_id, blocked_id),
  CONSTRAINT user_blocks_not_self CHECK (blocker_id <> blocked_id)
);

CREATE INDEX user_blocks_blocked_idx ON user_blocks (blocked_id, blocker_id);
