ALTER TABLE rating_points
    DROP CONSTRAINT rating_points_text_check;

ALTER TABLE rating_points
    ADD CONSTRAINT rating_points_text_check
    CHECK (text = btrim(text) AND char_length(text) BETWEEN 1 AND 200);
