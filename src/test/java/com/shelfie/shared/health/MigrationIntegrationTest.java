package com.shelfie.shared.health;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.util.UUID;
import javax.sql.DataSource;
import org.flywaydb.core.Flyway;
import org.flywaydb.core.api.FlywayException;
import org.flywaydb.core.api.MigrationVersion;
import org.flywaydb.core.api.output.MigrateResult;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.testcontainers.junit.jupiter.Container;
import org.testcontainers.junit.jupiter.Testcontainers;
import org.testcontainers.postgresql.PostgreSQLContainer;

@SpringBootTest
@Testcontainers
@Tag("integration")
class MigrationIntegrationTest {

  @Container
  static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer("postgres:18-alpine");

  @DynamicPropertySource
  static void datasource(DynamicPropertyRegistry registry) {
    registry.add("spring.datasource.url", POSTGRES::getJdbcUrl);
    registry.add("spring.datasource.username", POSTGRES::getUsername);
    registry.add("spring.datasource.password", POSTGRES::getPassword);
  }

  @Autowired Flyway flyway;

  @Autowired JdbcTemplate jdbcTemplate;

  @Autowired DataSource dataSource;

  @Test
  void appliesV1AndCreatesTheUsersTable() {
    assertThat(flyway.info().applied()).hasSize(8);
    assertThat(jdbcTemplate.queryForObject("SELECT count(*) FROM users", Integer.class)).isZero();
    assertThat(jdbcTemplate.queryForObject("SELECT to_regclass('catalog_entries')", String.class))
        .isEqualTo("catalog_entries");
    assertThat(jdbcTemplate.queryForObject("SELECT to_regclass('library_entries')", String.class))
        .isEqualTo("library_entries");
    assertThat(jdbcTemplate.queryForObject("SELECT to_regclass('parameters')", String.class))
        .isEqualTo("parameters");
    assertThat(jdbcTemplate.queryForObject("SELECT to_regclass('ratings')", String.class))
        .isEqualTo("ratings");
    assertThat(jdbcTemplate.queryForObject("SELECT to_regclass('rating_points')", String.class))
        .isEqualTo("rating_points");
    assertThat(
            jdbcTemplate.queryForObject("SELECT to_regclass('ranked_list_entries')", String.class))
        .isEqualTo("ranked_list_entries");
    assertThat(
            jdbcTemplate.queryForObject(
                "SELECT count(*) FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'parameters'",
                Integer.class))
        .isEqualTo(3);
  }

  @Test
  void runningMigrationsAgainDoesNothing() {
    MigrateResult result = flyway.migrate();

    assertThat(result.migrationsExecuted).isZero();
    assertThat(flyway.info().pending()).isEmpty();
    flyway.validate();
    assertThat(jdbcTemplate.queryForObject("SELECT count(*) FROM users", Integer.class)).isZero();
  }

  @Test
  void catalogIdentityIncludesMediaType() {
    String insert =
        """
        INSERT INTO catalog_entries
            (media_type, provider, external_id, title, metadata, fetched_at)
        VALUES ('movie', 'tmdb', 'unique-test', 'Test', '{}'::jsonb, now())
        """;
    jdbcTemplate.update(insert);
    org.assertj.core.api.Assertions.assertThatThrownBy(() -> jdbcTemplate.update(insert))
        .isInstanceOf(DuplicateKeyException.class);
    jdbcTemplate.update("DELETE FROM catalog_entries WHERE external_id = 'unique-test'");
  }

  @Test
  void rejectsAnInvalidLibraryStatus() {
    UUID userId =
        jdbcTemplate.queryForObject(
            "INSERT INTO users (email, username, password_hash) VALUES ('m@example.com', 'm', 'x') RETURNING id",
            (rs, rowNum) -> rs.getObject(1, java.util.UUID.class));
    UUID catalogId =
        jdbcTemplate.queryForObject(
            """
            INSERT INTO catalog_entries
                (media_type, provider, external_id, title, metadata, fetched_at)
            VALUES ('movie', 'tmdb', 'status-test', 'Test', '{}'::jsonb, now())
            RETURNING id
            """,
            (rs, rowNum) -> rs.getObject(1, java.util.UUID.class));
    org.assertj.core.api.Assertions.assertThatThrownBy(() ->
            jdbcTemplate.update(
                "INSERT INTO library_entries (user_id, catalog_id, status) VALUES (?, ?, 'bogus')",
                userId,
                catalogId))
        .isInstanceOf(DataIntegrityViolationException.class);
    jdbcTemplate.update("DELETE FROM users WHERE id = ?", userId);
    jdbcTemplate.update("DELETE FROM catalog_entries WHERE id = ?", catalogId);
  }

  @Test
  void refusesToApplyV2OverANonEmptyUsersTable() {
    String schema = "v2_guard";
    Flyway v1 =
        Flyway.configure()
            .dataSource(dataSource)
            .schemas(schema)
            .defaultSchema(schema)
            .locations("classpath:db/migration")
            .target(MigrationVersion.fromVersion("1"))
            .load();
    v1.migrate();
    new JdbcTemplate(dataSource).update("INSERT INTO " + schema + ".users (id) VALUES (uuidv7())");

    Flyway v2 =
        Flyway.configure()
            .dataSource(dataSource)
            .schemas(schema)
            .defaultSchema(schema)
            .locations("classpath:db/migration")
            .target(MigrationVersion.fromVersion("2"))
            .load();

    assertThatThrownBy(v2::migrate)
        .isInstanceOf(FlywayException.class)
        .hasMessageContaining("empty users table");
  }
}
