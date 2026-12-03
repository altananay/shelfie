package com.shelfie.accounts.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.UUID;
import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtException;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;

@Tag("unit")
class AccessTokenServiceTest {

  private static final String SECRET = "unit-test-secret-0123456789abcdef";
  private static final Instant NOW =
      Instant.now().truncatedTo(java.time.temporal.ChronoUnit.SECONDS);

  private final SecretKey key =
      new SecretKeySpec(SECRET.getBytes(StandardCharsets.UTF_8), "HmacSHA256");
  private final JwtDecoder decoder =
      NimbusJwtDecoder.withSecretKey(key).macAlgorithm(MacAlgorithm.HS256).build();
  private final AccessTokenService service =
      new AccessTokenService(
          NimbusJwtEncoder.withSecretKey(key).build(),
          new AuthProperties(
              SECRET, Duration.ofMinutes(15), Duration.ofDays(30), 5, Duration.ofMinutes(1)),
          Clock.fixed(NOW, ZoneOffset.UTC));

  @Test
  void issuesAnAccessTokenWithSubjectSessionAndExpiry() {
    UUID userId = UUID.randomUUID();
    UUID sessionId = UUID.randomUUID();

    AccessTokenService.IssuedAccessToken issued = service.issue(userId, sessionId);
    Jwt jwt = decoder.decode(issued.value());

    assertThat(issued.expiresInSeconds()).isEqualTo(900);
    assertThat(jwt.getSubject()).isEqualTo(userId.toString());
    assertThat(jwt.getClaimAsString("sid")).isEqualTo(sessionId.toString());
    assertThat(jwt.getExpiresAt()).isEqualTo(NOW.plus(Duration.ofMinutes(15)));
  }

  @Test
  void rejectsATamperedToken() {
    String token = service.issue(UUID.randomUUID(), UUID.randomUUID()).value();

    assertThatThrownBy(() -> decoder.decode(token + "x")).isInstanceOf(JwtException.class);
  }
}
