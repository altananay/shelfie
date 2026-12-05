package com.shelfie.library;

import com.shelfie.ratings.RatingService;
import java.math.BigDecimal;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Short transaction for status + rating/review; performs no provider I/O. */
@Service
public class LibraryDetailWriter {

  private final LibraryRepository library;
  private final RatingService ratings;

  public LibraryDetailWriter(LibraryRepository library, RatingService ratings) {
    this.library = library;
    this.ratings = ratings;
  }

  @Transactional
  public void update(
      UUID userId, UUID entryId, LibraryStatus status, BigDecimal rating, String review) {
    if (!library.updateStatus(userId, entryId, status)) {
      throw new LibraryNotFoundException();
    }
    ratings.save(entryId, rating, review);
  }
}
