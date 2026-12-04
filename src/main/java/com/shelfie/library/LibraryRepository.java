package com.shelfie.library;

import com.shelfie.catalog.CatalogItem;
import com.shelfie.catalog.CatalogType;
import com.shelfie.catalog.Provider;
import java.time.OffsetDateTime;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import org.springframework.dao.EmptyResultDataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

@Repository
public class LibraryRepository {

  private static final RowMapper<LibraryEntry> MAPPER =
      (rs, rowNum) ->
          new LibraryEntry(
              rs.getObject("entry_id", UUID.class),
              new CatalogItem(
                  Provider.from(rs.getString("provider")),
                  CatalogType.from(rs.getString("media_type")),
                  rs.getString("external_id"),
                  rs.getString("title"),
                  rs.getObject("year", Integer.class),
                  rs.getString("creator"),
                  rs.getString("cover_url")),
              LibraryStatus.from(rs.getString("status")),
              rs.getObject("added_at", OffsetDateTime.class).toInstant(),
              rs.getObject("updated_at", OffsetDateTime.class).toInstant());

  private static final String SELECT =
      """
      SELECT le.id AS entry_id, le.status, le.added_at, le.updated_at,
             ce.provider, ce.media_type, ce.external_id, ce.title, ce.year, ce.creator,
             ce.cover_url
      FROM library_entries le
      JOIN catalog_entries ce ON ce.id = le.catalog_id
      """;

  private final JdbcTemplate jdbc;

  public LibraryRepository(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  public UUID insert(UUID userId, UUID catalogId, LibraryStatus status) {
    return jdbc.queryForObject(
        """
        INSERT INTO library_entries (user_id, catalog_id, status)
        VALUES (?, ?, ?)
        RETURNING id
        """,
        (rs, rowNum) -> rs.getObject(1, UUID.class),
        userId,
        catalogId,
        status.value());
  }

  public List<LibraryEntry> list(
      UUID userId, CatalogType type, LibraryStatus status, int offset, int limit) {
    List<Object> args = new ArrayList<>();
    String where = where(userId, type, status, args);
    args.add(limit);
    args.add(offset);
    return jdbc.query(
        SELECT + where + " ORDER BY le.added_at DESC, le.id DESC LIMIT ? OFFSET ?",
        MAPPER,
        args.toArray());
  }

  public List<LibraryEntry> listAll(UUID userId, CatalogType type, LibraryStatus status) {
    List<Object> args = new ArrayList<>();
    String where = where(userId, type, status, args);
    return jdbc.query(
        SELECT + where + " ORDER BY le.added_at DESC, le.id DESC", MAPPER, args.toArray());
  }

  public long count(UUID userId, CatalogType type, LibraryStatus status) {
    List<Object> args = new ArrayList<>();
    String where = where(userId, type, status, args);
    Long total =
        jdbc.queryForObject(
            "SELECT count(*) FROM library_entries le"
                + " JOIN catalog_entries ce ON ce.id = le.catalog_id"
                + where,
            Long.class,
            args.toArray());
    return total == null ? 0 : total;
  }

  public Optional<LibraryEntry> findById(UUID userId, UUID entryId) {
    List<LibraryEntry> rows =
        jdbc.query(SELECT + " WHERE le.user_id = ? AND le.id = ?", MAPPER, userId, entryId);
    return rows.stream().findFirst();
  }

  public boolean updateStatus(UUID userId, UUID entryId, LibraryStatus status) {
    try {
      jdbc.queryForObject(
          """
          UPDATE library_entries
          SET status = ?, updated_at = now()
          WHERE id = ? AND user_id = ?
          RETURNING id
          """,
          (rs, rowNum) -> rs.getObject(1, UUID.class),
          status.value(),
          entryId,
          userId);
      return true;
    } catch (EmptyResultDataAccessException exception) {
      return false;
    }
  }

  public Set<LibraryKey> existingKeys(UUID userId, List<CatalogItem> items) {
    if (items.isEmpty()) {
      return Set.of();
    }
    List<Object> args = new ArrayList<>();
    args.add(userId);
    StringBuilder where = new StringBuilder(" AND (");
    for (int index = 0; index < items.size(); index++) {
      CatalogItem item = items.get(index);
      if (index > 0) {
        where.append(" OR ");
      }
      where.append("(ce.provider = ? AND ce.media_type = ? AND ce.external_id = ?)");
      args.add(item.provider().value());
      args.add(item.mediaType().value());
      args.add(item.externalId());
    }
    where.append(")");
    List<LibraryKey> rows =
        jdbc.query(
            """
            SELECT ce.provider, ce.media_type, ce.external_id
            FROM library_entries le
            JOIN catalog_entries ce ON ce.id = le.catalog_id
            WHERE le.user_id = ?
            """
                + where,
            (rs, rowNum) ->
                new LibraryKey(
                    Provider.from(rs.getString("provider")),
                    CatalogType.from(rs.getString("media_type")),
                    rs.getString("external_id")),
            args.toArray());
    return new HashSet<>(rows);
  }

  private static String where(
      UUID userId, CatalogType type, LibraryStatus status, List<Object> args) {
    StringBuilder where = new StringBuilder(" WHERE le.user_id = ?");
    args.add(userId);
    if (type != null) {
      where.append(" AND ce.media_type = ?");
      args.add(type.value());
    }
    if (status != null) {
      where.append(" AND le.status = ?");
      args.add(status.value());
    }
    return where.toString();
  }
}
