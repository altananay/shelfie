package com.shelfie.ratings;

import java.math.BigDecimal;
import java.time.OffsetDateTime;
import java.util.Collection;
import java.util.HashMap;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class RatingRepository {

  private static final org.springframework.jdbc.core.RowMapper<Rating> MAPPER =
      (rs, rowNum) ->
          new Rating(
              rs.getObject("library_entry_id", UUID.class),
              rs.getBigDecimal("score"),
              rs.getString("review"),
              rs.getObject("updated_at", OffsetDateTime.class).toInstant());

  private final JdbcTemplate jdbc;

  public RatingRepository(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  public Optional<Rating> find(UUID libraryEntryId) {
    return jdbc
        .query(
            """
            SELECT library_entry_id, score, review, updated_at
            FROM ratings
            WHERE library_entry_id = ?
            """,
            MAPPER,
            libraryEntryId)
        .stream()
        .findFirst();
  }

  public Map<UUID, Rating> findByEntryIds(Collection<UUID> entryIds) {
    if (entryIds.isEmpty()) {
      return Map.of();
    }
    String placeholders = String.join(", ", java.util.Collections.nCopies(entryIds.size(), "?"));
    Map<UUID, Rating> ratings = new HashMap<>();
    jdbc.query(
        "SELECT library_entry_id, score, review, updated_at FROM ratings"
            + " WHERE library_entry_id IN ("
            + placeholders
            + ")",
        rs -> {
          Rating rating = MAPPER.mapRow(rs, 0);
          ratings.put(rating.libraryEntryId(), rating);
        },
        entryIds.toArray());
    return ratings;
  }

  public void upsert(UUID libraryEntryId, BigDecimal score, String review) {
    jdbc.update(
        """
        INSERT INTO ratings (library_entry_id, score, review, updated_at)
        VALUES (?, ?, ?, now())
        ON CONFLICT (library_entry_id) DO UPDATE SET
            score = EXCLUDED.score,
            review = EXCLUDED.review,
            updated_at = now()
        """,
        libraryEntryId,
        score,
        review);
  }

  public void delete(UUID libraryEntryId) {
    jdbc.update("DELETE FROM ratings WHERE library_entry_id = ?", libraryEntryId);
  }
}
