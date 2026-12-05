package com.shelfie.ratings;

public enum RatingPointKind {
  PRO("pro"),
  CON("con");

  private final String value;

  RatingPointKind(String value) {
    this.value = value;
  }

  @com.fasterxml.jackson.annotation.JsonValue
  public String value() {
    return value;
  }

  @com.fasterxml.jackson.annotation.JsonCreator
  public static RatingPointKind from(String value) {
    for (RatingPointKind kind : values()) {
      if (kind.value.equalsIgnoreCase(value)) {
        return kind;
      }
    }
    throw new RatingPointValidationException("Geçersiz artı/eksi türü.");
  }
}
