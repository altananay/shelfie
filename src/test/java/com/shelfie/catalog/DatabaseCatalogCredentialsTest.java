package com.shelfie.catalog;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import com.shelfie.shared.parameters.ParameterService;
import java.util.Optional;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;

@Tag("unit")
class DatabaseCatalogCredentialsTest {

  private final ParameterService parameters = mock(ParameterService.class);
  private final DatabaseCatalogCredentials credentials = new DatabaseCatalogCredentials(parameters);

  @Test
  void readsCredentialsDynamically() {
    when(parameters.value("tmdb_access_token"))
        .thenReturn(Optional.of("first"), Optional.of("second"));
    when(parameters.value("rawg_api_key")).thenReturn(Optional.of("rawg"));

    assertThat(credentials.tmdbAccessToken()).isEqualTo("first");
    assertThat(credentials.tmdbAccessToken()).isEqualTo("second");
    assertThat(credentials.rawgApiKey()).isEqualTo("rawg");
  }

  @Test
  void fallsBackToTheDefaultOpenLibraryUserAgent() {
    when(parameters.value("open_library_user_agent")).thenReturn(Optional.empty());

    assertThat(credentials.openLibraryUserAgent()).contains("Shelfie");
  }
}
