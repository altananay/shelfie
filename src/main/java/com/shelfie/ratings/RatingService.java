package com.shelfie.ratings;

import java.math.BigDecimal;
import java.util.Collection;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import org.springframework.stereotype.Service;

@Service
public class RatingService {

  private static final BigDecimal HALF = new BigDecimal("0.5");
  private static final BigDecimal MAX = new BigDecimal("10");
  private static final int MAX_REVIEW = 2000;

  private final RatingRepository repository;

  public RatingService(RatingRepository repository) {
    this.repository = repository;
  }

  public Optional<Rating> find(UUID libraryEntryId) {
    return repository.find(libraryEntryId);
  }

  public Map<UUID, Rating> findByEntryIds(Collection<UUID> libraryEntryIds) {
    return repository.findByEntryIds(libraryEntryIds);
  }

  public void save(UUID libraryEntryId, BigDecimal score, String review) {
    String normalizedReview = normalizeReview(review);
    validate(score, normalizedReview);
    if (score == null && normalizedReview == null) {
      repository.delete(libraryEntryId);
      return;
    }
    repository.upsert(libraryEntryId, score, normalizedReview);
  }

  private static String normalizeReview(String review) {
    if (review == null) {
      return null;
    }
    String trimmed = review.trim();
    return trimmed.isEmpty() ? null : trimmed;
  }

  private static void validate(BigDecimal score, String review) {
    if (score != null) {
      if (score.compareTo(BigDecimal.ZERO) < 0 || score.compareTo(MAX) > 0) {
        throw new RatingValidationException("Puan 0 ile 10 arasında olmalı.");
      }
      if (score.remainder(HALF).compareTo(BigDecimal.ZERO) != 0) {
        throw new RatingValidationException("Puan 0,5 adımlarla girilmeli.");
      }
    }
    if (review != null && review.length() > MAX_REVIEW) {
      throw new RatingValidationException("Yorum en fazla 2000 karakter olabilir.");
    }
  }
}
