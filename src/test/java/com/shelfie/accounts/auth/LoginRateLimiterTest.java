package com.shelfie.accounts.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.ZoneOffset;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;

@Tag("unit")
class LoginRateLimiterTest {

  private final MutableClock clock = new MutableClock(Instant.parse("2026-01-01T00:00:00Z"));
  private final LoginRateLimiter limiter = new LoginRateLimiter(properties(), clock);

  @Test
  void blocksAfterFiveFailuresInTheWindow() {
    for (int attempt = 0; attempt < 5; attempt++) {
      limiter.acquire("alice|127.0.0.1");
    }

    assertThatThrownBy(() -> limiter.acquire("alice|127.0.0.1"))
        .isInstanceOfSatisfying(
            AuthException.class,
            exception -> {
              assertThat(exception.code()).isEqualTo("RATE_LIMITED");
              assertThat(exception.retryAfterSeconds()).isPositive();
            });
  }

  @Test
  void allowsAgainAfterTheWindow() {
    for (int attempt = 0; attempt < 5; attempt++) {
      limiter.acquire("alice|127.0.0.1");
    }
    clock.advance(Duration.ofSeconds(61));

    limiter.acquire("alice|127.0.0.1");
  }

  @Test
  void prunesExpiredKeysOnceTheMapGrows() {
    for (int index = 0; index < 300; index++) {
      limiter.acquire("key-" + index);
    }
    clock.advance(Duration.ofSeconds(61));

    limiter.acquire("probe");

    assertThat(limiter.trackedKeys()).isLessThan(300);
  }

  @Test
  void capsTheNumberOfTrackedKeys() {
    for (int index = 0; index < 4200; index++) {
      limiter.acquire("key-" + index);
    }

    assertThat(limiter.trackedKeys()).isLessThanOrEqualTo(4096);
  }

  @Test
  void successClearsTheWindow() {
    for (int attempt = 0; attempt < 5; attempt++) {
      limiter.acquire("alice|127.0.0.1");
    }
    limiter.success("alice|127.0.0.1");

    limiter.acquire("alice|127.0.0.1");
  }

  private static AuthProperties properties() {
    return new AuthProperties(
        "unit-test-secret-0123456789abcdef",
        Duration.ofMinutes(15),
        Duration.ofDays(30),
        5,
        Duration.ofMinutes(1));
  }

  private static final class MutableClock extends Clock {

    private Instant instant;

    private MutableClock(Instant instant) {
      this.instant = instant;
    }

    void advance(Duration duration) {
      instant = instant.plus(duration);
    }

    @Override
    public ZoneId getZone() {
      return ZoneOffset.UTC;
    }

    @Override
    public Clock withZone(ZoneId zone) {
      return this;
    }

    @Override
    public Instant instant() {
      return instant;
    }
  }
}
