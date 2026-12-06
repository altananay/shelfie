package com.shelfie.lists;

import com.shelfie.catalog.CatalogType;
import com.shelfie.library.LibraryDtos.LibraryItem;
import com.shelfie.library.LibraryService;
import com.shelfie.lists.ListsDtos.RankedEntry;
import com.shelfie.lists.ListsDtos.RankedList;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class RankedListService {

  static final int CAPACITY = 10;

  private final RankedListRepository repository;
  private final LibraryService library;

  public RankedListService(RankedListRepository repository, LibraryService library) {
    this.repository = repository;
    this.library = library;
  }

  public RankedList get(UUID userId, CatalogType mediaType) {
    List<RankedEntry> entries =
        repository.find(userId, mediaType).stream()
            .map(entry ->
                new RankedEntry(entry.position(), library.findItem(userId, entry.libraryEntryId())))
            .toList();
    return new RankedList(mediaType, CAPACITY, entries);
  }

  @Transactional
  public RankedList add(UUID userId, CatalogType mediaType, UUID entryId) {
    repository.lockUser(userId);
    LibraryItem item = library.findItem(userId, entryId);
    if (item.mediaType() != mediaType) {
      throw new RankedListValidationException("Kayıt bu listenin türüne uymuyor.");
    }
    List<UUID> ids = ids(userId, mediaType);
    if (ids.contains(entryId)) {
      throw new RankedListConflictException("Bu kayıt zaten En İyiler'de.");
    }
    if (ids.size() >= CAPACITY) {
      throw new RankedListConflictException("En İyiler listesi dolu.");
    }
    List<UUID> updated = new ArrayList<>(ids);
    updated.add(entryId);
    try {
      repository.replace(userId, mediaType, updated);
    } catch (org.springframework.dao.DuplicateKeyException exception) {
      throw new RankedListConflictException(
          "En İyiler listesi eşzamanlı değişti; yeniden deneyin.");
    }
    return get(userId, mediaType);
  }

  @Transactional
  public RankedList remove(UUID userId, CatalogType mediaType, UUID entryId) {
    repository.lockUser(userId);
    List<UUID> ids = ids(userId, mediaType);
    if (!ids.remove(entryId)) {
      throw new RankedListNotFoundException();
    }
    repository.replace(userId, mediaType, ids);
    return get(userId, mediaType);
  }

  @Transactional
  public RankedList reorder(UUID userId, CatalogType mediaType, List<UUID> entryIds) {
    repository.lockUser(userId);
    if (entryIds == null) {
      throw new RankedListValidationException("Sıra listesi gerekli.");
    }
    List<UUID> current = ids(userId, mediaType);
    if (entryIds.size() != current.size()
        || new HashSet<>(entryIds).size() != entryIds.size()
        || !new HashSet<>(entryIds).equals(new HashSet<>(current))) {
      throw new RankedListValidationException("Sıra listesi mevcut kayıtlarla eşleşmiyor.");
    }
    repository.replace(userId, mediaType, entryIds);
    return get(userId, mediaType);
  }

  private List<UUID> ids(UUID userId, CatalogType mediaType) {
    return new ArrayList<>(
        repository.find(userId, mediaType).stream().map(RankedListEntry::libraryEntryId).toList());
  }
}
