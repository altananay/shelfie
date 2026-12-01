package com.shelfie.accounts.auth;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Component;

@Component
public class LoginRateLimiter {

  private record Window(Instant start, int failures) {}

  private final int maxFailures;
  private final Duration window;
  private final Clock clock;
  private final Map<String, Window> windows = new ConcurrentHashMap<>();

  public LoginRateLimiter(AuthProperties properties, Clock clock) {
    this.maxFailures = properties.maxFailedLogins();
    this.window = properties.failureWindow();
    this.clock = clock;
  }

  public static String key(String identifier, String remoteAddress) {
    return identifier + "|" + (remoteAddress == null ? "unknown" : remoteAddress);
  }

  public void check(String key) {
    Window windowState = windows.get(key);
    if (windowState == null) {
      return;
    }
    Instant now = clock.instant();
    Instant end = windowState.start().plus(window);
    if (!now.isBefore(end)) {
      windows.remove(key, windowState);
      return;
    }
    if (windowState.failures() >= maxFailures) {
      long retryAfter = Math.max(1, Duration.between(now, end).toSeconds());
      throw AuthException.tooManyRequests(
          "RATE_LIMITED", "Çok fazla hatalı deneme; biraz sonra yeniden deneyin.", retryAfter);
    }
  }

  public void failure(String key) {
    windows.compute(
        key,
        (ignored, current) -> {
          Instant now = clock.instant();
          if (current == null || !now.isBefore(current.start().plus(window))) {
            return new Window(now, 1);
          }
          return new Window(current.start(), current.failures() + 1);
        });
  }

  public void success(String key) {
    windows.remove(key);
  }

  public void reset() {
    windows.clear();
  }
}
