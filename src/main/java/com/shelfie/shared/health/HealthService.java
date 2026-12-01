package com.shelfie.shared.health;

import java.sql.Connection;
import java.sql.SQLException;
import javax.sql.DataSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

@Service
public class HealthService {

  private static final Logger log = LoggerFactory.getLogger(HealthService.class);
  private final DataSource dataSource;

  public HealthService(DataSource dataSource) {
    this.dataSource = dataSource;
  }

  public HealthResponse check() {
    boolean databaseUp = false;
    try (Connection connection = dataSource.getConnection()) {
      databaseUp = connection.isValid(1);
    } catch (SQLException exception) {
      log.warn("Health check: database is unreachable");
    }
    return HealthResponse.of(databaseUp);
  }
}
