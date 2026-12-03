package com.shelfie.accounts.auth;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.Base64;
import java.util.HexFormat;
import java.util.UUID;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class RefreshTokenService {

  private static final SecureRandom RANDOM = new SecureRandom();
  private static final int TOKEN_BYTES = 32;

  private final SessionRepository sessions;
  private final AuthProperties properties;
  private final Clock clock;

  public RefreshTokenService(SessionRepository sessions, AuthProperties properties, Clock clock) {
    this.sessions = sessions;
    this.properties = properties;
    this.clock = clock;
  }

  @Transactional
  public IssuedRefresh create(UUID userId) {
    String raw = generate();
    UUID familyId = UUID.randomUUID();
    Instant expiresAt = clock.instant().plus(properties.refreshTokenTtl());
    UUID sessionId = sessions.insert(userId, familyId, hash(raw), expiresAt);
    return new IssuedRefresh(raw, sessionId, userId);
  }

  // The reuse/expiry branches revoke the family and then throw 401; that revocation must commit.
  @Transactional(noRollbackFor = AuthException.class)
  public IssuedRefresh rotate(String rawToken) {
    if (rawToken == null || rawToken.isBlank()) {
      throw invalidRefresh();
    }
    SessionRow session =
        sessions
            .findByRefreshHashForUpdate(hash(rawToken))
            .orElseThrow(RefreshTokenService::invalidRefresh);
    Instant now = clock.instant();

    if (session.rotatedAt() != null || session.revokedAt() != null) {
      // Reuse of an already rotated token: revoke the whole device family.
      sessions.revokeFamily(session.familyId(), now);
      throw invalidRefresh();
    }
    if (!session.expiresAt().isAfter(now)) {
      sessions.revokeFamily(session.familyId(), now);
      throw invalidRefresh();
    }

    String nextRaw = generate();
    UUID nextSessionId =
        sessions.insert(
            session.userId(),
            session.familyId(),
            hash(nextRaw),
            now.plus(properties.refreshTokenTtl()));
    sessions.markRotated(session.id(), now);
    return new IssuedRefresh(nextRaw, nextSessionId, session.userId());
  }

  @Transactional
  public void revokeForSession(UUID userId, UUID sessionId) {
    SessionRow session =
        sessions
            .findById(sessionId)
            .orElseThrow(() -> AuthException.unauthorized("UNAUTHORIZED", "Oturum bulunamadı."));
    if (!session.userId().equals(userId)) {
      throw AuthException.unauthorized("UNAUTHORIZED", "Oturum bulunamadı.");
    }
    sessions.revokeFamily(session.familyId(), clock.instant());
  }

  public static String hash(String token) {
    try {
      byte[] digest =
          MessageDigest.getInstance("SHA-256").digest(token.getBytes(StandardCharsets.UTF_8));
      return HexFormat.of().formatHex(digest);
    } catch (NoSuchAlgorithmException exception) {
      throw new IllegalStateException("SHA-256 is not available", exception);
    }
  }

  private static String generate() {
    byte[] bytes = new byte[TOKEN_BYTES];
    RANDOM.nextBytes(bytes);
    return Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
  }

  private static AuthException invalidRefresh() {
    return AuthException.unauthorized(
        "INVALID_REFRESH", "Oturum yenilenemedi; yeniden giriş yapın.");
  }

  public record IssuedRefresh(String token, UUID sessionId, UUID userId) {}

  public Duration refreshTokenTtl() {
    return properties.refreshTokenTtl();
  }
}
