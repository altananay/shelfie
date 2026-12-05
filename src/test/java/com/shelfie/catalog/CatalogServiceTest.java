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
    assertThat(result.warnings()).containsExactly("Bir katalog kaynağı kullanılamıyor.");
  }

  @Test
  void returnsFastProviderResultsAtTheSoftDeadline() {
    CatalogService service =
        new CatalogService(
            List.of(
                new FakeProvider(Provider.TMDB, Set.of(CatalogType.MOVIE), "The Matrix", false),
                new SlowProvider()),
            repository,
            clock);

    long started = System.nanoTime();
    CatalogSearchResult result = service.search("dune", null, 20);
    long elapsedMillis = (System.nanoTime() - started) / 1_000_000;

    assertThat(result.items()).extracting(CatalogItem::title).contains("The Matrix");
    assertThat(result.warnings()).isNotEmpty();
    assertThat(elapsedMillis).isLessThan(3_000);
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

  @Test
  void resolvesProviderDetailsAndUpsertsTheCatalogRow() {
    CatalogItem item =
        new CatalogItem(
            Provider.OPEN_LIBRARY,
            CatalogType.BOOK,
            "/works/OL1W",
            "Dune",
            1965,
            "Frank Herbert",
            null);
    CatalogEntry saved =
        new CatalogEntry(
            UUID.randomUUID(),
            item,
            "{\"title\":\"Dune\"}",
            Instant.parse("2026-01-01T00:00:00Z"),
            Instant.parse("2026-01-01T00:00:00Z"));
    when(repository.find(Provider.OPEN_LIBRARY, CatalogType.BOOK, "/works/OL1W"))
        .thenReturn(java.util.Optional.empty());
    when(repository.upsert(
            org.mockito.ArgumentMatchers.any(CatalogItem.class),
            org.mockito.ArgumentMatchers.anyString(),
            org.mockito.ArgumentMatchers.any()))
        .thenReturn(saved);
    CatalogService service =
        new CatalogService(
            List.of(new DetailProvider(Provider.OPEN_LIBRARY, CatalogType.BOOK, item)),
            repository,
            clock);

    CatalogEntry entry = service.resolve(Provider.OPEN_LIBRARY, CatalogType.BOOK, "/works/OL1W");

    assertThat(entry).isSameAs(saved);
    org.mockito.Mockito.verify(repository)
        .upsert(item, "{\"title\":\"Dune\"}", Instant.parse("2026-01-01T00:00:00Z"));
  }

  private static final class DetailProvider implements CatalogProvider {
    private final Provider provider;
    private final CatalogType type;
    private final CatalogItem item;

    private DetailProvider(Provider provider, CatalogType type, CatalogItem item) {
      this.provider = provider;
      this.type = type;
      this.item = item;
    }

    @Override
    public Provider provider() {
      return provider;
    }

    @Override
    public Set<CatalogType> supportedTypes() {
      return Set.of(type);
    }

    @Override
    public List<CatalogItem> search(String query, CatalogType ignored, int limit) {
      return List.of();
    }

    @Override
    public ProviderDetails details(CatalogType ignored, String externalId) {
      return new ProviderDetails(item, "{\"title\":\"Dune\"}");
    }
  }

  private static final class SlowProvider implements CatalogProvider {
    @Override
    public Provider provider() {
      return Provider.OPEN_LIBRARY;
    }

    @Override
    public Set<CatalogType> supportedTypes() {
      return Set.of(CatalogType.BOOK);
    }

    @Override
    public List<CatalogItem> search(String query, CatalogType type, int limit) {
      try {
        Thread.sleep(5_000);
      } catch (InterruptedException exception) {
        Thread.currentThread().interrupt();
      }
      return List.of();
    }

    @Override
    public ProviderDetails details(CatalogType type, String externalId) {
      throw new ProviderException("not expected");
    }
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
