package com.shelfie.accounts.auth;

import java.time.OffsetDateTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.core.RowMapper;
import org.springframework.stereotype.Repository;

@Repository
public class UserRepository {

  private static final RowMapper<UserAccount> MAPPER =
      (rs, rowNum) ->
          new UserAccount(
              rs.getObject("id", UUID.class),
              rs.getString("email"),
              rs.getString("username"),
              rs.getString("password_hash"),
              rs.getObject("created_at", OffsetDateTime.class).toInstant());

  private final JdbcTemplate jdbc;

  public UserRepository(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  public Optional<UserAccount> findByIdentifier(String identifier) {
    List<UserAccount> rows =
        jdbc.query(
            "SELECT id, email, username, password_hash, created_at FROM users"
                + " WHERE email = ? OR username = ? LIMIT 1",
            MAPPER,
            identifier,
            identifier);
    return rows.stream().findFirst();
  }

  public Optional<UserAccount> findById(UUID id) {
    List<UserAccount> rows =
        jdbc.query(
            "SELECT id, email, username, password_hash, created_at FROM users WHERE id = ?",
            MAPPER,
            id);
    return rows.stream().findFirst();
  }

  public boolean existsAny() {
    Integer count = jdbc.queryForObject("SELECT count(*) FROM users", Integer.class);
    return count != null && count > 0;
  }

  public UUID insert(String email, String username, String passwordHash) {
    return jdbc.queryForObject(
        "INSERT INTO users (email, username, password_hash) VALUES (?, ?, ?) RETURNING id",
        (rs, rowNum) -> rs.getObject(1, UUID.class),
        email,
        username,
        passwordHash);
  }

  public void delete(UUID id) {
    jdbc.update("DELETE FROM users WHERE id = ?", id);
  }
}
