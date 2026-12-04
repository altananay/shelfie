package com.shelfie.catalog;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;

@Tag("unit")
class CatalogServiceTest {

  private final CatalogRepository repository = mock(CatalogRepository.class);
  private final Clock clock = Clock.fixed(Instant.parse("2026-01-01T00:00:00Z"), ZoneOffset.UTC);

  @Test
  void searchesAllTypesAndCollectsProviderWarnings() {
    CatalogService service =
        new CatalogService(
            List.of(
                new FakeProvider(Provider.TMDB, Set.of(CatalogType.MOVIE), "The Matrix", false),
                new FakeProvider(Provider.OPEN_LIBRARY, Set.of(CatalogType.BOOK), "Dune", false),
                new FakeProvider(Provider.RAWG, Set.of(CatalogType.GAME), "Hades", true)),
            repository,
            clock);

    CatalogSearchResult result = service.search("dune", null, 20);

    assertThat(result.items()).extracting(CatalogItem::title).contains("The Matrix", "Dune");
    assertThat(result.warnings()).hasSize(1).first().asString().contains("RAWG");
  }

  @Test
  void failsWhenEveryProviderFails() {
    CatalogService service =
        new CatalogService(
            List.of(
                new FakeProvider(Provider.TMDB, Set.of(CatalogType.MOVIE), "The Matrix", true),
                new FakeProvider(Provider.RAWG, Set.of(CatalogType.GAME), "Hades", true)),
            repository,
            clock);

    assertThatThrownBy(() -> service.search("dune", null, 20))
        .isInstanceOf(ProviderUnavailableException.class);
  }

  @Test
  void rejectsShortQueries() {
    CatalogService service = new CatalogService(List.of(), repository, clock);

    assertThatThrownBy(() -> service.search("d", null, 20))
        .isInstanceOf(CatalogValidationException.class);
  }

  @Test
  void reusesACachedCatalogEntryWithoutCallingTheProvider() {
    CatalogItem item =
        new CatalogItem(
            Provider.TMDB, CatalogType.MOVIE, "603", "The Matrix", 1999, "Wachowski", null);
    CatalogEntry cached =
        new CatalogEntry(
            UUID.randomUUID(),
            item,
            "{}",
            Instant.parse("2026-01-01T00:00:00Z"),
            Instant.parse("2026-01-01T00:00:00Z"));
    when(repository.find(Provider.TMDB, CatalogType.MOVIE, "603"))
        .thenReturn(java.util.Optional.of(cached));
    CatalogService service =
        new CatalogService(
            List.of(new FakeProvider(Provider.TMDB, Set.of(CatalogType.MOVIE), "x", false)),
            repository,
            clock);

    CatalogEntry entry = service.resolve(Provider.TMDB, CatalogType.MOVIE, "603");

    assertThat(entry).isSameAs(cached);
  }

  private static final class FakeProvider implements CatalogProvider {
    private final Provider provider;
    private final Set<CatalogType> types;
    private final String title;
    private final boolean fail;

    private FakeProvider(Provider provider, Set<CatalogType> types, String title, boolean fail) {
      this.provider = provider;
      this.types = types;
      this.title = title;
      this.fail = fail;
    }

    @Override
    public Provider provider() {
      return provider;
    }

    @Override
    public Set<CatalogType> supportedTypes() {
      return types;
    }

    @Override
    public List<CatalogItem> search(String query, CatalogType type, int limit) {
      if (fail) {
        throw new ProviderException("test failure");
      }
      return List.of(new CatalogItem(provider, type, "1", title, 2000, null, null));
    }

    @Override
    public ProviderDetails details(CatalogType type, String externalId) {
      throw new ProviderException("details not expected");
    }
  }
}
