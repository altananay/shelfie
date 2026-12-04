package com.shelfie.catalog;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonValue;

public enum CatalogType {
  MOVIE("movie"),
  TV("tv"),
  BOOK("book"),
  GAME("game");

  private final String value;

  CatalogType(String value) {
    this.value = value;
  }

  @JsonValue
  public String value() {
    return value;
  }

  @JsonCreator(mode = JsonCreator.Mode.DELEGATING)
  public static CatalogType from(String value) {
    for (CatalogType type : values()) {
      if (type.value.equalsIgnoreCase(value)) {
        return type;
      }
    }
    throw new IllegalArgumentException("Unknown catalog type: " + value);
  }
}
