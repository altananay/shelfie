package com.shelfie.library;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonValue;

public enum LibraryStatus {
  PLANNED("planned"),
  IN_PROGRESS("in_progress"),
  COMPLETED("completed"),
  DROPPED("dropped");

  private final String value;

  LibraryStatus(String value) {
    this.value = value;
  }

  @JsonValue
  public String value() {
    return value;
  }

  @JsonCreator(mode = JsonCreator.Mode.DELEGATING)
  public static LibraryStatus from(String value) {
    for (LibraryStatus status : values()) {
      if (status.value.equalsIgnoreCase(value)) {
        return status;
      }
    }
    throw new IllegalArgumentException("Unknown library status: " + value);
  }
}
