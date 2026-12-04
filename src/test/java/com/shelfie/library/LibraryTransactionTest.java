package com.shelfie.library;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import com.shelfie.accounts.auth.AuthIntegrationTestSupport;
import com.shelfie.catalog.CatalogDraft;
import com.shelfie.catalog.CatalogItem;
import com.shelfie.catalog.CatalogRepository;
import com.shelfie.catalog.CatalogService;
import com.shelfie.catalog.CatalogType;
import com.shelfie.catalog.Provider;
import com.shelfie.catalog.ProviderDetails;
import com.shelfie.library.LibraryDtos.AddRequest;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.context.annotation.Primary;
import org.springframework.dao.DataIntegrityViolationException;

@Tag("integration")
@Import(LibraryTransactionTest.Config.class)
class LibraryTransactionTest extends AuthIntegrationTestSupport {

  @Autowired CatalogService catalogService;
  @Autowired CatalogRepository catalogRepository;
  @Autowired LibraryService libraryService;

  @Test
  void catalogWriteRollsBackWhenTheLibraryInsertFails() {
    CatalogItem item =
        new CatalogItem(
            Provider.TMDB, CatalogType.MOVIE, "rollback-test", "Rollback", 2024, null, null);
    CatalogDraft draft = new CatalogDraft(null, new ProviderDetails(item, "{}"));
    when(catalogService.prepare(Provider.TMDB, CatalogType.MOVIE, "rollback-test"))
        .thenReturn(draft);
    when(catalogService.commit(draft))
        .thenAnswer(invocation ->
            catalogRepository.upsert(item, "{}", Instant.parse("2026-01-01T00:00:00Z")));

    assertThatThrownBy(() ->
            libraryService.add(
                UUID.randomUUID(),
                new AddRequest(Provider.TMDB, CatalogType.MOVIE, "rollback-test")))
        .isInstanceOf(DataIntegrityViolationException.class);

    assertThat(jdbc.queryForObject("SELECT count(*) FROM catalog_entries", Integer.class)).isZero();
    assertThat(jdbc.queryForObject("SELECT count(*) FROM library_entries", Integer.class)).isZero();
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
