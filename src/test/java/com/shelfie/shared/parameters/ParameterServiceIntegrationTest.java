package com.shelfie.shared.parameters;

import static org.assertj.core.api.Assertions.assertThat;

import com.shelfie.accounts.auth.AuthIntegrationTestSupport;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;

@Tag("integration")
class ParameterServiceIntegrationTest extends AuthIntegrationTestSupport {

  @Autowired ParameterService parameters;

  @Test
  void readsTheCurrentDatabaseValueWithoutCaching() {
    jdbc.update("INSERT INTO parameters (name, value) VALUES ('tmdb_access_token', 'first')");

    assertThat(parameters.value("tmdb_access_token")).contains("first");

    jdbc.update("UPDATE parameters SET value = 'second' WHERE name = 'tmdb_access_token'");

    assertThat(parameters.value("tmdb_access_token")).contains("second");
  }

  @Test
  void ignoresBlankValuesAndUnknownNames() {
    jdbc.update("INSERT INTO parameters (name, value) VALUES ('rawg_api_key', '   ')");

    assertThat(parameters.value("rawg_api_key")).isEmpty();
    assertThat(parameters.value("missing")).isEmpty();
  }
}
