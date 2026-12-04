CREATE TABLE ratings (
    id uuid PRIMARY KEY DEFAULT uuidv7(),
    library_entry_id uuid NOT NULL UNIQUE
        REFERENCES library_entries (id) ON DELETE CASCADE,
    score numeric(3,1),
    review text,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    CHECK (
        score IS NULL
        OR (score >= 0 AND score <= 10 AND score * 2 = trunc(score * 2))
    ),
    CHECK (review IS NULL OR char_length(review) <= 2000),
    CHECK (score IS NOT NULL OR (review IS NOT NULL AND btrim(review) <> ''))
);
