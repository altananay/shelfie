package com.shelfie.library;

import com.shelfie.catalog.CatalogItem;
import java.time.Instant;
import java.util.UUID;

public record LibraryEntry(
    UUID id, CatalogItem item, LibraryStatus status, Instant addedAt, Instant updatedAt) {}
