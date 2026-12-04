package com.shelfie.catalog;

import java.sql.Timestamp;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

@Repository
public class CatalogRepository {

  private static final RowMapper<CatalogEntry> MAPPER =
      (rs, rowNum) -> {
        CatalogItem item =
            new CatalogItem(
                Provider.from(rs.getString("provider")),
                CatalogType.from(rs.getString("media_type")),
                rs.getString("external_id"),
                rs.getString("title"),
                rs.getObject("year", Integer.class),
                rs.getString("creator"),
                rs.getString("cover_url"));
        return new CatalogEntry(
            rs.getObject("id", UUID.class),
            item,
            rs.getString("metadata"),
            rs.getObject("fetched_at", OffsetDateTime.class).toInstant(),
            rs.getObject("created_at", OffsetDateTime.class).toInstant());
      };

  private final JdbcTemplate jdbc;

  public CatalogRepository(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  public Optional<CatalogEntry> find(Provider provider, CatalogType mediaType, String externalId) {
    List<CatalogEntry> rows =
        jdbc.query(
            """
            SELECT id, provider, media_type, external_id, title, year, creator, cover_url,
                   metadata::text AS metadata, fetched_at, created_at
            FROM catalog_entries
            WHERE provider = ? AND media_type = ? AND external_id = ?
            """,
            MAPPER,
            provider.value(),
            mediaType.value(),
            externalId);
    return rows.stream().findFirst();
  }

  public CatalogEntry upsert(CatalogItem item, String metadataJson, Instant fetchedAt) {
    return jdbc.queryForObject(
        """
        INSERT INTO catalog_entries
            (media_type, provider, external_id, title, year, creator, cover_url, metadata, fetched_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, CAST(? AS jsonb), ?)
        ON CONFLICT (provider, media_type, external_id)
        DO UPDATE SET
            title = EXCLUDED.title,
            year = EXCLUDED.year,
            creator = EXCLUDED.creator,
            cover_url = EXCLUDED.cover_url,
            metadata = EXCLUDED.metadata,
            fetched_at = EXCLUDED.fetched_at
        RETURNING id, provider, media_type, external_id, title, year, creator, cover_url,
                  metadata::text AS metadata, fetched_at, created_at
        """,
        MAPPER,
        item.mediaType().value(),
        item.provider().value(),
        item.externalId(),
        item.title(),
        item.year(),
        item.creator(),
        item.coverUrl(),
        metadataJson,
        Timestamp.from(fetchedAt));
  }
}
