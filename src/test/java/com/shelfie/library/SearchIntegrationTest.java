package com.shelfie.library;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import com.shelfie.accounts.auth.AuthIntegrationTestSupport;
import com.shelfie.catalog.CatalogItem;
import com.shelfie.catalog.CatalogSearchResult;
import com.shelfie.catalog.CatalogService;
import com.shelfie.catalog.CatalogType;
import com.shelfie.catalog.Provider;
import com.shelfie.catalog.ProviderNotFoundException;
import com.shelfie.catalog.ProviderUnavailableException;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.context.annotation.Primary;
import org.springframework.http.MediaType;

@Tag("integration")
@Import(SearchIntegrationTest.Config.class)
class SearchIntegrationTest extends AuthIntegrationTestSupport {

  @Autowired CatalogService catalogService;

  @Test
  void marksEntriesAlreadyInTheLibraryAndKeepsWarnings() throws Exception {
    TokenResponse tokens = setup();
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    UUID firstId = seedCatalog("603", "The Matrix");
    UUID secondId = seedCatalog("604", "The Matrix Reloaded");
    jdbc.update("INSERT INTO library_entries (user_id, catalog_id) VALUES (?, ?)", userId, firstId);

    when(catalogService.search(eq("matrix"), isNull(), eq(20)))
        .thenReturn(
            new CatalogSearchResult(
                List.of(item("603", "The Matrix"), item("604", "The Matrix Reloaded")),
                List.of("Bir katalog kaynağı kullanılamıyor.")));

    mockMvc
        .perform(get("/v1/search?q=matrix&type=all").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.items[0].inLibrary").value(true))
        .andExpect(jsonPath("$.items[1].inLibrary").value(false))
        .andExpect(jsonPath("$.warnings[0]").value("Bir katalog kaynağı kullanılamıyor."));

    assertThat(secondId).isNotNull();
  }

  @Test
  void searchRequiresAuthentication() throws Exception {
    mockMvc.perform(get("/v1/search?q=matrix")).andExpect(status().isUnauthorized());
  }

  @Test
  void mapsProviderUnavailableTo503() throws Exception {
    TokenResponse tokens = setup();
    when(catalogService.search(eq("provider-down"), isNull(), eq(20)))
        .thenThrow(new ProviderUnavailableException("down"));

    mockMvc
        .perform(get("/v1/search?q=provider-down").header("Authorization", bearer(tokens)))
        .andExpect(status().isServiceUnavailable())
        .andExpect(jsonPath("$.code").value("PROVIDER_UNAVAILABLE"));
  }

  @Test
  void mapsProviderNotFoundTo404OnAdd() throws Exception {
    TokenResponse tokens = setup();
    when(catalogService.prepare(
            org.mockito.ArgumentMatchers.any(),
            org.mockito.ArgumentMatchers.any(),
            org.mockito.ArgumentMatchers.any()))
        .thenThrow(new ProviderNotFoundException("missing"));

    mockMvc
        .perform(
            post("/v1/library")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    "{\"provider\":\"tmdb\",\"mediaType\":\"movie\",\"externalId\":\"missing\"}"))
        .andExpect(status().isNotFound())
        .andExpect(jsonPath("$.code").value("NOT_FOUND"));
  }

  private UUID seedCatalog(String externalId, String title) {
    return jdbc.queryForObject(
        """
        INSERT INTO catalog_entries
            (media_type, provider, external_id, title, year, creator, cover_url, metadata, fetched_at)
        VALUES ('movie', 'tmdb', ?, ?, 1999, NULL, NULL, '{}'::jsonb, now())
        RETURNING id
        """,
        (rs, rowNum) -> rs.getObject(1, UUID.class),
        externalId,
        title);
  }

  private static CatalogItem item(String externalId, String title) {
    return new CatalogItem(Provider.TMDB, CatalogType.MOVIE, externalId, title, 1999, null, null);
  }

  @TestConfiguration(proxyBeanMethods = false)
  static class Config {
    @Bean
    @Primary
    CatalogService catalogService() {
      return mock(CatalogService.class);
    }
  }
}
