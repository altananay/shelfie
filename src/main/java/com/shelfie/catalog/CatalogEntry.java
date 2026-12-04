package com.shelfie.catalog;

import java.time.Instant;
import java.util.UUID;

public record CatalogEntry(
    UUID id, CatalogItem item, String metadataJson, Instant fetchedAt, Instant createdAt) {}
