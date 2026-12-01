package com.shelfie.accounts.auth;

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
public class SessionRepository {

  private static final RowMapper<SessionRow> MAPPER =
      (rs, rowNum) ->
          new SessionRow(
              rs.getObject("id", UUID.class),
              rs.getObject("user_id", UUID.class),
              rs.getObject("family_id", UUID.class),
              rs.getString("refresh_hash"),
              rs.getObject("expires_at", OffsetDateTime.class).toInstant(),
              nullableInstant(rs.getObject("rotated_at", OffsetDateTime.class)),
              nullableInstant(rs.getObject("revoked_at", OffsetDateTime.class)));

  private static Instant nullableInstant(OffsetDateTime value) {
    return value == null ? null : value.toInstant();
  }

  private final JdbcTemplate jdbc;

  public SessionRepository(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  public UUID insert(UUID userId, UUID familyId, String refreshHash, Instant expiresAt) {
    return jdbc.queryForObject(
        "INSERT INTO sessions (user_id, family_id, refresh_hash, expires_at)"
            + " VALUES (?, ?, ?, ?) RETURNING id",
        (rs, rowNum) -> rs.getObject(1, UUID.class),
        userId,
        familyId,
        refreshHash,
        Timestamp.from(expiresAt));
  }

  public Optional<SessionRow> findByRefreshHashForUpdate(String refreshHash) {
    List<SessionRow> rows =
        jdbc.query(
            "SELECT id, user_id, family_id, refresh_hash, expires_at, rotated_at, revoked_at"
                + " FROM sessions WHERE refresh_hash = ? FOR UPDATE",
            MAPPER,
            refreshHash);
    return rows.stream().findFirst();
  }

  public Optional<SessionRow> findById(UUID id) {
    List<SessionRow> rows =
        jdbc.query(
            "SELECT id, user_id, family_id, refresh_hash, expires_at, rotated_at, revoked_at"
                + " FROM sessions WHERE id = ?",
            MAPPER,
            id);
    return rows.stream().findFirst();
  }

  public void markRotated(UUID id, Instant at) {
    jdbc.update(
        "UPDATE sessions SET rotated_at = ?, last_used_at = ? WHERE id = ? AND rotated_at IS NULL",
        Timestamp.from(at),
        Timestamp.from(at),
        id);
  }

  public void revokeFamily(UUID familyId, Instant at) {
    jdbc.update(
        "UPDATE sessions SET revoked_at = ? WHERE family_id = ? AND revoked_at IS NULL",
        Timestamp.from(at),
        familyId);
  }
}
