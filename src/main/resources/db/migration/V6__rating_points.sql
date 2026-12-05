CREATE TABLE rating_points (
    id uuid PRIMARY KEY DEFAULT uuidv7(),
    library_entry_id uuid NOT NULL
        REFERENCES library_entries (id) ON DELETE CASCADE,
    kind text NOT NULL,
    text text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now(),
    CONSTRAINT rating_points_kind_check CHECK (kind IN ('pro', 'con')),
    CONSTRAINT rating_points_text_check
        CHECK (text = btrim(text) AND char_length(text) BETWEEN 1 AND 200),
    CONSTRAINT rating_points_entry_kind_text_key
        UNIQUE (library_entry_id, kind, text)
);

CREATE INDEX rating_points_entry_created_idx
    ON rating_points (library_entry_id, created_at, id);
