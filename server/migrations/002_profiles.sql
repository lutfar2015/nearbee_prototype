CREATE TABLE user_profiles (
  user_id uuid PRIMARY KEY REFERENCES app_users(id) ON DELETE CASCADE,
  username text NOT NULL,
  full_name text NOT NULL,
  date_of_birth date NOT NULL,
  gender text,
  show_gender boolean NOT NULL DEFAULT false,
  occupation text,
  bio text NOT NULL DEFAULT '',
  avatar_url text,
  avatar_blurhash text,
  cover_url text,
  username_changed_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT user_profiles_full_name_length CHECK (char_length(full_name) BETWEEN 2 AND 50),
  CONSTRAINT user_profiles_bio_length CHECK (char_length(bio) <= 150),
  CONSTRAINT user_profiles_occupation_length CHECK (occupation IS NULL OR char_length(occupation) <= 40),
  CONSTRAINT user_profiles_username_format CHECK (
    username ~ '^[a-z0-9._]{3,30}$' AND username !~ '[._]{2}'
  )
);

CREATE UNIQUE INDEX user_profiles_username_lower_unique
  ON user_profiles (lower(username));

CREATE TABLE profile_interests (
  user_id uuid NOT NULL REFERENCES user_profiles(user_id) ON DELETE CASCADE,
  interest_label text NOT NULL,
  position smallint NOT NULL CHECK (position BETWEEN 0 AND 9),
  PRIMARY KEY (user_id, interest_label),
  UNIQUE (user_id, position),
  CONSTRAINT profile_interests_label_length CHECK (char_length(interest_label) BETWEEN 1 AND 40)
);

CREATE TABLE profile_social_links (
  user_id uuid NOT NULL REFERENCES user_profiles(user_id) ON DELETE CASCADE,
  platform text NOT NULL CHECK (platform IN ('instagram', 'tiktok', 'facebook', 'x')),
  handle text NOT NULL,
  PRIMARY KEY (user_id, platform),
  CONSTRAINT profile_social_handle_format CHECK (handle ~ '^[A-Za-z0-9._]{1,30}$')
);
