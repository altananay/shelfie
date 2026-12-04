package com.shelfie.catalog;

import java.util.Objects;

/** A catalog lookup that may come from the local cache or a provider response. */
public record CatalogDraft(CatalogEntry cached, ProviderDetails details) {

  public CatalogDraft {
    if ((cached == null) == (details == null)) {
      throw new IllegalArgumentException("Exactly one of cached/details must be set");
    }
    Objects.requireNonNull(cached == null ? details.item() : cached, "catalog draft");
  }
}
