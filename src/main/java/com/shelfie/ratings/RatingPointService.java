package com.shelfie.ratings;

import java.util.List;
import java.util.UUID;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;

@Service
public class RatingPointService {

  private static final int MAX_TEXT = 200;

  private final RatingPointRepository repository;

  public RatingPointService(RatingPointRepository repository) {
    this.repository = repository;
  }

  public List<RatingPoint> findByEntryId(UUID libraryEntryId) {
    return repository.findByEntryId(libraryEntryId);
  }

  public RatingPoint add(UUID libraryEntryId, RatingPointKind kind, String text) {
    if (kind == null) {
      throw new RatingPointValidationException("Artı/eksi türü gerekli.");
    }
    String normalized = text == null ? null : text.trim();
    if (normalized == null || normalized.isEmpty()) {
      throw new RatingPointValidationException("Metin boş olamaz.");
    }
    if (normalized.length() > MAX_TEXT) {
      throw new RatingPointValidationException("Metin en fazla 200 karakter olabilir.");
    }
    if (repository.exists(libraryEntryId, kind, normalized)) {
      throw new RatingPointConflictException("Bu madde zaten ekli.");
    }
    try {
      return repository.insert(libraryEntryId, kind, normalized);
    } catch (DuplicateKeyException exception) {
      throw new RatingPointConflictException("Bu madde zaten ekli.");
    }
  }

  public boolean delete(UUID libraryEntryId, UUID pointId) {
    return repository.delete(libraryEntryId, pointId);
  }
}
