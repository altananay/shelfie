package com.shelfie.lists;

import com.shelfie.catalog.CatalogType;
import java.util.List;
import java.util.UUID;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

@Repository
public class RankedListRepository {

  private static final org.springframework.jdbc.core.RowMapper<RankedListEntry> MAPPER =
      (rs, rowNum) ->
          new RankedListEntry(rs.getObject("library_entry_id", UUID.class), rs.getInt("position"));

  private final JdbcTemplate jdbc;

  public RankedListRepository(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  public void lockUser(UUID userId) {
    jdbc.queryForObject("SELECT id FROM users WHERE id = ? FOR UPDATE", UUID.class, userId);
  }

  public List<RankedListEntry> find(UUID userId, CatalogType mediaType) {
    return jdbc.query(
        """
        SELECT library_entry_id, position
        FROM ranked_list_entries
        WHERE user_id = ? AND media_type = ?
        ORDER BY position ASC
        """,
        MAPPER,
        userId,
        mediaType.value());
  }

  @Transactional
  public void replace(UUID userId, CatalogType mediaType, List<UUID> entryIds) {
    jdbc.update(
        "DELETE FROM ranked_list_entries WHERE user_id = ? AND media_type = ?",
        userId,
        mediaType.value());
    for (int index = 0; index < entryIds.size(); index++) {
      jdbc.update(
          """
          INSERT INTO ranked_list_entries
              (user_id, media_type, library_entry_id, position)
          VALUES (?, ?, ?, ?)
          """,
          userId,
          mediaType.value(),
          entryIds.get(index),
          index);
    }
  }
}
