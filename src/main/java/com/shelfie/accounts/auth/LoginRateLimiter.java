package com.shelfie.accounts.auth;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Comparator;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.stereotype.Component;

@Component
public class LoginRateLimiter {

  private static final int MAX_KEYS = 4096;
  private static final int PRUNE_THRESHOLD = 256;

  private record Window(Instant start, int attempts) {}

  private final int maxAttempts;
  private final Duration window;
  private final Clock clock;
  private final Map<String, Window> windows = new ConcurrentHashMap<>();
  private final Object lock = new Object();

  public LoginRateLimiter(AuthProperties properties, Clock clock) {
    this.maxAttempts = properties.maxFailedLogins();
    this.window = properties.failureWindow();
    this.clock = clock;
  }

  public static String key(String identifier, String remoteAddress) {
    return identifier + "|" + (remoteAddress == null ? "unknown" : remoteAddress);
  }

  /**
   * Atomically admits one attempt for the key. Counting starts before password verification, so
   * parallel attempts cannot slip past the limit; a successful login clears the window.
   */
  public void acquire(String key) {
    Instant now = clock.instant();
    synchronized (lock) {
      pruneExpired(now);
      Window current = windows.get(key);
      if (current == null) {
        evictOneIfFull(now);
        windows.put(key, new Window(now, 1));
        return;
      }
      Instant end = current.start().plus(window);
      if (!now.isBefore(end)) {
        windows.put(key, new Window(now, 1));
        return;
      }
      if (current.attempts() >= maxAttempts) {
        long retryAfter = Math.max(1, Duration.between(now, end).toSeconds());
        throw AuthException.tooManyRequests(
            "RATE_LIMITED", "Çok fazla hatalı deneme; biraz sonra yeniden deneyin.", retryAfter);
      }
      windows.put(key, new Window(current.start(), current.attempts() + 1));
    }
  }

  public void success(String key) {
    synchronized (lock) {
      windows.remove(key);
    }
  }

  public void reset() {
    synchronized (lock) {
      windows.clear();
    }
  }

  int trackedKeys() {
    return windows.size();
  }

  private void pruneExpired(Instant now) {
    if (windows.size() <= PRUNE_THRESHOLD) {
      return;
    }
    windows.entrySet().removeIf(entry -> !now.isBefore(entry.getValue().start().plus(window)));
  }

  private void evictOneIfFull(Instant now) {
    if (windows.size() < MAX_KEYS) {
      return;
    }
    pruneExpired(now);
    if (windows.size() < MAX_KEYS) {
      return;
    }
    String oldest =
        windows.entrySet().stream()
            .min(Comparator.comparing(entry -> entry.getValue().start()))
            .map(Map.Entry::getKey)
            .orElse(null);
    if (oldest != null) {
      windows.remove(oldest);
    }
  }
}
