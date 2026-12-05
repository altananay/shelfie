package com.shelfie.ratings;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record Rating(UUID libraryEntryId, BigDecimal score, String review, Instant updatedAt) {}
