package com.shelfie.library;

import com.shelfie.catalog.CatalogEntry;
import com.shelfie.catalog.CatalogItem;
import com.shelfie.catalog.CatalogSearchResult;
import com.shelfie.catalog.CatalogService;
import com.shelfie.catalog.CatalogType;
import com.shelfie.library.LibraryDtos.AddRequest;
import com.shelfie.library.LibraryDtos.LibraryItem;
import com.shelfie.library.LibraryDtos.LibraryListResponse;
import com.shelfie.library.LibraryDtos.SearchItem;
import com.shelfie.library.LibraryDtos.SearchResponse;
import java.util.List;
import java.util.Set;
import java.util.UUID;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class LibraryService {

  private final CatalogService catalog;
  private final LibraryRepository repository;

  public LibraryService(CatalogService catalog, LibraryRepository repository) {
    this.catalog = catalog;
    this.repository = repository;
  }

  @Transactional
  public LibraryItem add(UUID userId, AddRequest request) {
    CatalogEntry catalogEntry =
        catalog.resolve(request.provider(), request.mediaType(), request.externalId());
    try {
      UUID entryId = repository.insert(userId, catalogEntry.id());
      return repository
          .findById(userId, entryId)
          .map(LibraryService::toItem)
          .orElseThrow(LibraryNotFoundException::new);
    } catch (DuplicateKeyException exception) {
      throw new LibraryEntryExistsException();
    }
  }

  public SearchResponse search(UUID userId, String query, String typeValue, int limit) {
    CatalogType type = parseType(typeValue);
    CatalogSearchResult result = catalog.search(query, type, limit);
    Set<LibraryKey> existing = repository.existingKeys(userId, result.items());
    List<SearchItem> items =
        result.items().stream()
            .map(item -> toSearchItem(item, existing.contains(key(item))))
            .toList();
    return new SearchResponse(items, result.warnings());
  }

  public LibraryListResponse list(
      UUID userId, String typeValue, String statusValue, int offset, int limit) {
    if (offset < 0 || limit < 1 || limit > 100) {
      throw new com.shelfie.catalog.CatalogValidationException("Sayfalama geçersiz.");
    }
    CatalogType type = parseType(typeValue);
    LibraryStatus status = parseStatus(statusValue);
    List<LibraryItem> items =
        repository.list(userId, type, status, offset, limit).stream()
            .map(LibraryService::toItem)
            .toList();
    return new LibraryListResponse(items, offset, limit, repository.count(userId, type, status));
  }

  public LibraryItem updateStatus(UUID userId, UUID entryId, LibraryStatus status) {
    if (!repository.updateStatus(userId, entryId, status)) {
      throw new LibraryNotFoundException();
    }
    return repository
        .findById(userId, entryId)
        .map(LibraryService::toItem)
        .orElseThrow(LibraryNotFoundException::new);
  }

  public static UUID userId(org.springframework.security.oauth2.jwt.Jwt jwt) {
    try {
      return UUID.fromString(jwt.getSubject());
    } catch (RuntimeException exception) {
      throw new LibraryUnauthorizedException();
    }
  }

  private static CatalogType parseType(String value) {
    if (value == null || value.isBlank() || "all".equalsIgnoreCase(value)) {
      return null;
    }
    try {
      return CatalogType.from(value);
    } catch (IllegalArgumentException exception) {
      throw new com.shelfie.catalog.CatalogValidationException("Geçersiz tür.");
    }
  }

  private static LibraryStatus parseStatus(String value) {
    if (value == null || value.isBlank()) {
      return null;
    }
    try {
      return LibraryStatus.from(value);
    } catch (IllegalArgumentException exception) {
      throw new com.shelfie.catalog.CatalogValidationException("Geçersiz durum.");
    }
  }

  private static LibraryItem toItem(LibraryEntry entry) {
    CatalogItem item = entry.item();
    return new LibraryItem(
        entry.id(),
        item.provider(),
        item.mediaType(),
        item.externalId(),
        item.title(),
        item.year(),
        item.creator(),
        item.coverUrl(),
        entry.status(),
        entry.addedAt(),
        entry.updatedAt());
  }

  private static SearchItem toSearchItem(CatalogItem item, boolean inLibrary) {
    return new SearchItem(
        item.provider(),
        item.mediaType(),
        item.externalId(),
        item.title(),
        item.year(),
        item.creator(),
        item.coverUrl(),
        inLibrary);
  }

  private static LibraryKey key(CatalogItem item) {
    return new LibraryKey(item.provider(), item.mediaType(), item.externalId());
  }
}
