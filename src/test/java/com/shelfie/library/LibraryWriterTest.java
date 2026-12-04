package com.shelfie.library;

import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import com.shelfie.catalog.CatalogDraft;
import com.shelfie.catalog.CatalogEntry;
import com.shelfie.catalog.CatalogItem;
import com.shelfie.catalog.CatalogService;
import com.shelfie.catalog.CatalogType;
import com.shelfie.catalog.Provider;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;

@Tag("unit")
class LibraryWriterTest {

  private final CatalogService catalog = mock(CatalogService.class);
  private final LibraryRepository repository = mock(LibraryRepository.class);
  private final LibraryWriter writer = new LibraryWriter(catalog, repository);

  @Test
  void mapsOnlyTheUserForeignKeyToUnauthorized() {
    CatalogDraft draft = draft();
    when(catalog.commit(draft)).thenReturn(draft.cached());
    when(repository.insert(any(), any(), any()))
        .thenThrow(
            new DataIntegrityViolationException("insert failed: library_entries_user_id_fkey"));

    assertThatThrownBy(() -> writer.add(UUID.randomUUID(), draft, null))
        .isInstanceOf(LibraryUnauthorizedException.class);
  }

  @Test
  void leavesOtherIntegrityFailuresAsServerErrors() {
    CatalogDraft draft = draft();
    when(catalog.commit(draft)).thenReturn(draft.cached());
    when(repository.insert(any(), any(), any()))
        .thenThrow(
            new DataIntegrityViolationException("insert failed: library_entries_catalog_id_fkey"));

    assertThatThrownBy(() -> writer.add(UUID.randomUUID(), draft, null))
        .isInstanceOf(DataIntegrityViolationException.class)
        .isNotInstanceOf(LibraryUnauthorizedException.class);
  }

  private static CatalogDraft draft() {
    CatalogItem item =
        new CatalogItem(Provider.TMDB, CatalogType.MOVIE, "603", "The Matrix", 1999, null, null);
    CatalogEntry entry =
        new CatalogEntry(
            UUID.randomUUID(),
            item,
            "{}",
            Instant.parse("2026-01-01T00:00:00Z"),
            Instant.parse("2026-01-01T00:00:00Z"));
    return new CatalogDraft(entry, null);
  }
}
