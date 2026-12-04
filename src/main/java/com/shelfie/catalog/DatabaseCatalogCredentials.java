package com.shelfie.catalog;

import com.shelfie.shared.parameters.ParameterService;
import org.springframework.stereotype.Component;

@Component
class DatabaseCatalogCredentials implements CatalogCredentials {

  private static final String TMDB_ACCESS_TOKEN = "tmdb_access_token";
  private static final String RAWG_API_KEY = "rawg_api_key";
  private static final String OPEN_LIBRARY_USER_AGENT = "open_library_user_agent";
  private static final String DEFAULT_USER_AGENT = "Shelfie/0.1 (personal catalog)";

  private final ParameterService parameters;

  DatabaseCatalogCredentials(ParameterService parameters) {
    this.parameters = parameters;
  }

  @Override
  public String tmdbAccessToken() {
    return parameters.value(TMDB_ACCESS_TOKEN).orElse(null);
  }

  @Override
  public String rawgApiKey() {
    return parameters.value(RAWG_API_KEY).orElse(null);
  }

  @Override
  public String openLibraryUserAgent() {
    return parameters.value(OPEN_LIBRARY_USER_AGENT).orElse(DEFAULT_USER_AGENT);
  }
}
