package com.shelfie.library;

import com.shelfie.catalog.CatalogDraft;
import com.shelfie.catalog.CatalogItem;
import com.shelfie.catalog.CatalogSearchResult;
import com.shelfie.catalog.CatalogService;
import com.shelfie.catalog.CatalogType;
import com.shelfie.library.LibraryDtos.AddRequest;
import com.shelfie.library.LibraryDtos.LibraryDetail;
import com.shelfie.library.LibraryDtos.LibraryItem;
import com.shelfie.library.LibraryDtos.LibraryListResponse;
import com.shelfie.library.LibraryDtos.LibraryPoint;
import com.shelfie.library.LibraryDtos.SearchItem;
import com.shelfie.library.LibraryDtos.SearchResponse;
import com.shelfie.ratings.Rating;
import com.shelfie.ratings.RatingPoint;
import com.shelfie.ratings.RatingPointKind;
import com.shelfie.ratings.RatingPointService;
import com.shelfie.ratings.RatingService;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import org.springframework.stereotype.Service;

@Service
public class LibraryService {

  private final CatalogService catalog;
  private final LibraryRepository repository;
  private final LibraryWriter writer;
  private final LibraryDetailWriter detailWriter;
  private final RatingService ratings;
  private final RatingPointService points;

  public LibraryService(
      CatalogService catalog,
      LibraryRepository repository,
      LibraryWriter writer,
      LibraryDetailWriter detailWriter,
      RatingService ratings,
      RatingPointService points) {
    this.catalog = catalog;
    this.repository = repository;
    this.writer = writer;
    this.detailWriter = detailWriter;
    this.ratings = ratings;
    this.points = points;
  }

  public LibraryItem add(UUID userId, AddRequest request) {
    CatalogDraft draft =
        catalog.prepare(request.provider(), request.mediaType(), request.externalId());
    return writer.add(userId, draft, request.status());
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
      UUID userId,
      String typeValue,
      String statusValue,
      Boolean rated,
      String sortValue,
      int offset,
      int limit) {
    if (offset < 0 || limit < 1 || limit > 100) {
      throw new com.shelfie.catalog.CatalogValidationException("Sayfalama geçersiz.");
    }
    CatalogType type = parseType(typeValue);
    LibraryStatus status = parseStatus(statusValue);
    LibrarySort sort = LibrarySort.from(sortValue);
    boolean ratedFilter = rated != null;
    boolean ratedOnly = Boolean.TRUE.equals(rated);

    if (ratedFilter || sort == LibrarySort.RATING) {
      List<LibraryEntry> all = repository.listAll(userId, type, status);
      Map<UUID, Rating> ratingMap =
          ratings.findByEntryIds(all.stream().map(LibraryEntry::id).toList());
      List<LibraryEntry> filtered =
          ratedFilter
              ? all.stream()
                  .filter(entry -> {
                    Rating rating = ratingMap.get(entry.id());
                    boolean hasScore = rating != null && rating.score() != null;
                    return ratedOnly ? hasScore : !hasScore;
                  })
                  .toList()
              : all;
      List<LibraryEntry> sorted = new ArrayList<>(filtered);
      sorted.sort(order(sort, ratingMap));
      int from = Math.min(offset, sorted.size());
      int to = Math.min(from + limit, sorted.size());
      List<LibraryItem> items =
          sorted.subList(from, to).stream()
              .map(entry -> toItem(entry, ratingMap.get(entry.id())))
              .toList();
      return new LibraryListResponse(items, offset, limit, sorted.size());
    }

    List<LibraryEntry> entries = repository.list(userId, type, status, offset, limit);
    Map<UUID, Rating> ratingMap =
        ratings.findByEntryIds(entries.stream().map(LibraryEntry::id).toList());
    List<LibraryItem> items =
        entries.stream().map(entry -> toItem(entry, ratingMap.get(entry.id()))).toList();
    return new LibraryListResponse(items, offset, limit, repository.count(userId, type, status));
  }

  public LibraryCounts counts(UUID userId) {
    Map<CatalogType, Long> rated = new EnumMap<>(CatalogType.class);
    Map<CatalogType, Long> planned = new EnumMap<>(CatalogType.class);
    for (CatalogType type : CatalogType.values()) {
      planned.put(type, repository.count(userId, type, LibraryStatus.PLANNED));
      List<LibraryEntry> entries = repository.listAll(userId, type, null);
      Map<UUID, Rating> ratingMap =
          ratings.findByEntryIds(entries.stream().map(LibraryEntry::id).toList());
      rated.put(
          type,
          entries.stream()
              .filter(entry ->
                  ratingMap.containsKey(entry.id()) && ratingMap.get(entry.id()).score() != null)
              .count());
    }
    return new LibraryCounts(toCounts(rated), toCounts(planned));
  }

  private static List<LibraryCounts.TypeCount> toCounts(Map<CatalogType, Long> counts) {
    return java.util.Arrays.stream(CatalogType.values())
        .map(type -> new LibraryCounts.TypeCount(type.value(), counts.getOrDefault(type, 0L)))
        .toList();
  }

  private static Comparator<LibraryEntry> order(LibrarySort sort, Map<UUID, Rating> ratingMap) {
    Comparator<LibraryEntry> added =
        Comparator.comparing(LibraryEntry::addedAt)
            .reversed()
            .thenComparing(LibraryEntry::id, Comparator.reverseOrder());
    if (sort != LibrarySort.RATING) {
      return added;
    }
    return Comparator.comparing(
            (LibraryEntry entry) ->
                ratingMap.containsKey(entry.id()) ? ratingMap.get(entry.id()).score() : null,
            Comparator.nullsLast(Comparator.reverseOrder()))
        .thenComparing(added);
  }

  public LibraryItem findItem(UUID userId, UUID entryId) {
    LibraryEntry entry =
        repository.findById(userId, entryId).orElseThrow(LibraryNotFoundException::new);
    Rating rating = ratings.find(entryId).orElse(null);
    return toItem(entry, rating);
  }

  public LibraryDetail detail(UUID userId, UUID entryId) {
    LibraryEntry entry =
        repository.findById(userId, entryId).orElseThrow(LibraryNotFoundException::new);
    Rating rating = ratings.find(entryId).orElse(null);
    List<LibraryPoint> pointList =
        points.findByEntryId(entryId).stream().map(LibraryService::toPoint).toList();
    return toDetail(entry, rating, pointList);
  }

  public LibraryDetail updateDetail(
      UUID userId, UUID entryId, LibraryStatus status, BigDecimal rating, String review) {
    detailWriter.update(userId, entryId, status, rating, review);
    return detail(userId, entryId);
  }

  public LibraryPoint addPoint(UUID userId, UUID entryId, RatingPointKind kind, String text) {
    repository.findById(userId, entryId).orElseThrow(LibraryNotFoundException::new);
    return toPoint(points.add(entryId, kind, text));
  }

  public void deletePoint(UUID userId, UUID entryId, UUID pointId) {
    repository.findById(userId, entryId).orElseThrow(LibraryNotFoundException::new);
    if (!points.delete(entryId, pointId)) {
      throw new LibraryNotFoundException();
    }
  }

  public LibraryItem updateStatus(UUID userId, UUID entryId, LibraryStatus status) {
    if (!repository.updateStatus(userId, entryId, status)) {
      throw new LibraryNotFoundException();
    }
    LibraryEntry entry =
        repository.findById(userId, entryId).orElseThrow(LibraryNotFoundException::new);
    Rating rating = ratings.find(entryId).orElse(null);
    return toItem(entry, rating);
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

  static LibraryItem toItem(LibraryEntry entry) {
    return toItem(entry, null);
  }

  static LibraryItem toItem(LibraryEntry entry, Rating rating) {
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
        rating == null ? null : rating.score(),
        entry.status(),
        entry.addedAt(),
        entry.updatedAt());
  }

  static LibraryPoint toPoint(RatingPoint point) {
    return new LibraryPoint(point.id(), point.kind(), point.text(), point.createdAt());
  }

  static LibraryDetail toDetail(LibraryEntry entry, Rating rating, List<LibraryPoint> points) {
    CatalogItem item = entry.item();
    return new LibraryDetail(
        entry.id(),
        item.provider(),
        item.mediaType(),
        item.externalId(),
        item.title(),
        item.year(),
        item.creator(),
        item.coverUrl(),
        rating == null ? null : rating.score(),
        rating == null ? null : rating.review(),
        points,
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
