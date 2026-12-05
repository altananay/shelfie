package com.shelfie.ratings;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.UUID;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class RatingPointRepository {

  private static final org.springframework.jdbc.core.RowMapper<RatingPoint> MAPPER =
      (rs, rowNum) ->
          new RatingPoint(
              rs.getObject("id", UUID.class),
              rs.getObject("library_entry_id", UUID.class),
              RatingPointKind.valueOf(rs.getString("kind").toUpperCase(java.util.Locale.ROOT)),
              rs.getString("text"),
              rs.getObject("created_at", OffsetDateTime.class).toInstant());

  private final JdbcTemplate jdbc;

  public RatingPointRepository(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  public List<RatingPoint> findByEntryId(UUID libraryEntryId) {
    return jdbc.query(
        """
        SELECT id, library_entry_id, kind, text, created_at
        FROM rating_points
        WHERE library_entry_id = ?
        ORDER BY created_at ASC, id ASC
        """,
        MAPPER,
        libraryEntryId);
  }

  public boolean exists(UUID libraryEntryId, RatingPointKind kind, String text) {
    Boolean exists =
        jdbc.queryForObject(
            """
            SELECT EXISTS (
                SELECT 1 FROM rating_points
                WHERE library_entry_id = ? AND kind = ? AND text = ?
            )
            """,
            Boolean.class,
            libraryEntryId,
            kind.value(),
            text);
    return Boolean.TRUE.equals(exists);
  }

  public RatingPoint insert(UUID libraryEntryId, RatingPointKind kind, String text) {
    return jdbc.queryForObject(
        """
        INSERT INTO rating_points (library_entry_id, kind, text)
        VALUES (?, ?, ?)
        RETURNING id, library_entry_id, kind, text, created_at
        """,
        MAPPER,
        libraryEntryId,
        kind.value(),
        text);
  }

  public boolean delete(UUID libraryEntryId, UUID pointId) {
    return jdbc.update(
            "DELETE FROM rating_points WHERE id = ? AND library_entry_id = ?",
            pointId,
            libraryEntryId)
        > 0;
  }
}
