package com.shelfie.shared.health;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.sql.Connection;
import java.sql.SQLException;
import javax.sql.DataSource;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;

@Tag("unit")
class HealthServiceTest {

  private final DataSource dataSource = mock(DataSource.class);

  @Test
  void reportsUpWhenDatabaseAnswers() throws SQLException {
    Connection connection = mock(Connection.class);
    when(dataSource.getConnection()).thenReturn(connection);
    when(connection.isValid(1)).thenReturn(true);

    HealthResponse response = new HealthService(dataSource).check();

    assertThat(response.status()).isEqualTo("UP");
    assertThat(response.components()).containsEntry("app", "UP").containsEntry("db", "UP");
  }

  @Test
  void reportsDownWhenDatabaseIsUnreachable() throws SQLException {
    when(dataSource.getConnection()).thenThrow(new SQLException("database is down"));

    HealthResponse response = new HealthService(dataSource).check();

    assertThat(response.status()).isEqualTo("DOWN");
    assertThat(response.components()).containsEntry("app", "UP").containsEntry("db", "DOWN");
  }
}
