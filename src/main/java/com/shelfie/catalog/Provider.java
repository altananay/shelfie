package com.shelfie.catalog;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonValue;

public enum Provider {
  TMDB("tmdb"),
  OPEN_LIBRARY("open_library"),
  RAWG("rawg");

  private final String value;

  Provider(String value) {
    this.value = value;
  }

  @JsonValue
  public String value() {
    return value;
  }

  public String displayName() {
    return switch (this) {
      case TMDB -> "TMDB";
      case OPEN_LIBRARY -> "Open Library";
      case RAWG -> "RAWG";
    };
  }

  @JsonCreator(mode = JsonCreator.Mode.DELEGATING)
  public static Provider from(String value) {
    for (Provider provider : values()) {
      if (provider.value.equalsIgnoreCase(value)) {
        return provider;
      }
    }
    throw new IllegalArgumentException("Unknown provider: " + value);
  }
}
