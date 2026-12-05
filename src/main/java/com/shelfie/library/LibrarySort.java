package com.shelfie.library;

import com.shelfie.catalog.CatalogValidationException;

public enum LibrarySort {
  ADDED("added"),
  RATING("rating");

  private final String value;

  LibrarySort(String value) {
    this.value = value;
  }

  public String value() {
    return value;
  }

  public static LibrarySort from(String value) {
    if (value == null || value.isBlank()) {
      return ADDED;
    }
    for (LibrarySort sort : values()) {
      if (sort.value.equalsIgnoreCase(value)) {
        return sort;
      }
    }
    throw new CatalogValidationException("Geçersiz sıralama.");
  }
}
