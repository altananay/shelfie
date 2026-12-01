DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM users) THEN
        RAISE EXCEPTION 'V2__auth requires an empty users table (walking-skeleton schema)';
    END IF;
END $$;

ALTER TABLE users
    ADD COLUMN email text,
    ADD COLUMN username text,
    ADD COLUMN password_hash text,
    ADD COLUMN singleton boolean NOT NULL DEFAULT true;

ALTER TABLE users
    ALTER COLUMN email SET NOT NULL,
    ALTER COLUMN username SET NOT NULL,
    ALTER COLUMN password_hash SET NOT NULL;

ALTER TABLE users ADD CONSTRAINT ck_users_singleton CHECK (singleton);
CREATE UNIQUE INDEX ux_users_singleton ON users (singleton);
CREATE UNIQUE INDEX ux_users_email_lower ON users (lower(email));
CREATE UNIQUE INDEX ux_users_username_lower ON users (lower(username));

CREATE TABLE sessions (
    id uuid PRIMARY KEY DEFAULT uuidv7(),
    user_id uuid NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    family_id uuid NOT NULL,
    refresh_hash text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    expires_at timestamptz NOT NULL,
    rotated_at timestamptz,
    revoked_at timestamptz,
    last_used_at timestamptz
);

CREATE UNIQUE INDEX ux_sessions_refresh_hash ON sessions (refresh_hash);
CREATE INDEX ix_sessions_family ON sessions (family_id);
CREATE INDEX ix_sessions_user ON sessions (user_id);
