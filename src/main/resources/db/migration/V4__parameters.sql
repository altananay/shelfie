CREATE TABLE parameters (
    id uuid PRIMARY KEY DEFAULT uuidv7(),
    name text NOT NULL UNIQUE,
    value text NOT NULL
);
