CREATE TABLE ranked_list_entries (
    id uuid PRIMARY KEY DEFAULT uuidv7(),
    user_id uuid NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    media_type text NOT NULL,
    library_entry_id uuid NOT NULL
        REFERENCES library_entries (id) ON DELETE CASCADE,
    position integer NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT ranked_list_media_type_check
        CHECK (media_type IN ('movie', 'tv', 'book', 'game')),
    CONSTRAINT ranked_list_position_check CHECK (position BETWEEN 0 AND 9),
    CONSTRAINT ranked_list_user_media_entry_key
        UNIQUE (user_id, media_type, library_entry_id),
    CONSTRAINT ranked_list_user_media_position_key
        UNIQUE (user_id, media_type, position)
);

CREATE INDEX ranked_list_user_media_idx
    ON ranked_list_entries (user_id, media_type, position);
