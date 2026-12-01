package com.shelfie.shared.health;

import java.util.Map;

/** The public health contract: no database address, version, secret or user data. */
public record HealthResponse(String status, Map<String, String> components) {

  static HealthResponse of(boolean databaseUp) {
    String componentStatus = databaseUp ? "UP" : "DOWN";
    return new HealthResponse(componentStatus, Map.of("app", "UP", "db", componentStatus));
  }
}
