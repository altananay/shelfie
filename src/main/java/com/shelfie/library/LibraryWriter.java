package com.shelfie.library;

import com.shelfie.catalog.CatalogDraft;
import com.shelfie.catalog.CatalogEntry;
import com.shelfie.catalog.CatalogService;
import java.util.UUID;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Short transaction around catalog commit + library insert; never performs provider I/O. */
@Service
public class LibraryWriter {

  private final CatalogService catalog;
  private final LibraryRepository repository;

  public LibraryWriter(CatalogService catalog, LibraryRepository repository) {
    this.catalog = catalog;
    this.repository = repository;
  }

  @Transactional
  public LibraryDtos.LibraryItem add(UUID userId, CatalogDraft draft, LibraryStatus status) {
    CatalogEntry catalogEntry = catalog.commit(draft);
    try {
      UUID entryId =
          repository.insert(
              userId, catalogEntry.id(), status == null ? LibraryStatus.PLANNED : status);
      return repository
          .findById(userId, entryId)
          .map(LibraryService::toItem)
          .orElseThrow(LibraryNotFoundException::new);
    } catch (DuplicateKeyException exception) {
      throw new LibraryEntryExistsException();
    } catch (DataIntegrityViolationException exception) {
      if (isUserForeignKey(exception)) {
        throw new LibraryUnauthorizedException();
      }
      throw exception;
    }
  }

  private static boolean isUserForeignKey(DataIntegrityViolationException exception) {
    Throwable cause = exception;
    while (cause != null) {
      if (cause.getMessage() != null
          && cause.getMessage().contains("library_entries_user_id_fkey")) {
        return true;
      }
      cause = cause.getCause();
    }
    return false;
  }
}
