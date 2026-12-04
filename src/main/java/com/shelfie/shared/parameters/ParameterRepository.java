package com.shelfie.shared.parameters;

import java.util.List;
import java.util.Optional;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class ParameterRepository {

  private final JdbcTemplate jdbc;

  public ParameterRepository(JdbcTemplate jdbc) {
    this.jdbc = jdbc;
  }

  public Optional<String> findValue(String name) {
    List<String> values =
        jdbc.query(
            "SELECT value FROM parameters WHERE name = ?", (rs, rowNum) -> rs.getString(1), name);
    return values.stream().findFirst();
  }
}
