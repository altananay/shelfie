CREATE TABLE catalog_entries (
    id uuid PRIMARY KEY DEFAULT uuidv7(),
    media_type text NOT NULL CHECK (media_type IN ('movie', 'tv', 'book', 'game')),
    provider text NOT NULL CHECK (provider IN ('tmdb', 'open_library', 'rawg')),
    external_id text NOT NULL,
    title text NOT NULL,
    year integer,
    creator text,
    cover_url text,
    metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
    fetched_at timestamptz NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (provider, media_type, external_id)
);

CREATE TABLE library_entries (
    id uuid PRIMARY KEY DEFAULT uuidv7(),
    user_id uuid NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    catalog_id uuid NOT NULL REFERENCES catalog_entries (id) ON DELETE CASCADE,
    status text NOT NULL DEFAULT 'planned'
        CHECK (status IN ('planned', 'in_progress', 'completed', 'dropped')),
    added_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (user_id, catalog_id)
);

CREATE INDEX ix_catalog_entries_provider_type
    ON catalog_entries (provider, media_type);
CREATE INDEX ix_library_entries_user_added
    ON library_entries (user_id, added_at DESC);
CREATE INDEX ix_library_entries_user_status
    ON library_entries (user_id, status);
