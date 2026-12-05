package com.shelfie.ratings;

import java.time.Instant;
import java.util.UUID;

public record RatingPoint(
    UUID id, UUID libraryEntryId, RatingPointKind kind, String text, Instant createdAt) {}
