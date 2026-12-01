package com.shelfie.accounts.auth;

import com.shelfie.accounts.auth.AuthDtos.AccountResponse;
import com.shelfie.accounts.auth.AuthDtos.LoginRequest;
import com.shelfie.accounts.auth.AuthDtos.RefreshRequest;
import com.shelfie.accounts.auth.AuthDtos.SetupRequest;
import com.shelfie.accounts.auth.AuthDtos.StatusResponse;
import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import java.util.Optional;
import java.util.UUID;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthService {

  private static final Logger log = LoggerFactory.getLogger(AuthService.class);

  private final UserRepository users;
  private final RefreshTokenService refreshTokens;
  private final AccessTokenService accessTokens;
  private final LoginRateLimiter rateLimiter;
  private final PasswordEncoder passwordEncoder;
  private final String dummyHash;

  public AuthService(
      UserRepository users,
      RefreshTokenService refreshTokens,
      AccessTokenService accessTokens,
      LoginRateLimiter rateLimiter,
      PasswordEncoder passwordEncoder) {
    this.users = users;
    this.refreshTokens = refreshTokens;
    this.accessTokens = accessTokens;
    this.rateLimiter = rateLimiter;
    this.passwordEncoder = passwordEncoder;
    // Equalize the unknown-identifier path against a real hash.
    this.dummyHash = passwordEncoder.encode("shelfie-dummy-password-" + UUID.randomUUID());
  }

  public StatusResponse status() {
    return new StatusResponse(users.existsAny());
  }

  @Transactional
  public TokenResponse setup(SetupRequest request) {
    if (users.existsAny()) {
      throw AuthException.conflict("ACCOUNT_EXISTS", "Yerel hesap zaten kurulmuş.");
    }
    String email = Identifier.normalize(request.email());
    String username = Identifier.normalize(request.username());
    Identifier.requireValidEmail(email);
    Identifier.requireValidUsername(username);
    Identifier.requireValidPassword(request.password());

    UUID userId;
    try {
      userId = users.insert(email, username, passwordEncoder.encode(request.password()));
    } catch (DuplicateKeyException exception) {
      throw AuthException.conflict("ACCOUNT_EXISTS", "Yerel hesap zaten kurulmuş.");
    }
    log.info("Local account created");
    return issue(userId);
  }

  @Transactional
  public TokenResponse login(LoginRequest request, String remoteAddress) {
    String identifier = Identifier.normalize(request.identifier());
    String rateKey = LoginRateLimiter.key(identifier, remoteAddress);
    rateLimiter.acquire(rateKey);

    Optional<UserAccount> account = users.findByIdentifier(identifier);
    if (account.isEmpty()) {
      passwordEncoder.matches(request.password(), dummyHash);
      log.info("Login failed");
      throw invalidCredentials();
    }
    if (!passwordEncoder.matches(request.password(), account.get().passwordHash())) {
      log.info("Login failed");
      throw invalidCredentials();
    }

    rateLimiter.success(rateKey);
    log.info("Login succeeded");
    return issue(account.get().id());
  }

  // No outer transaction: rotate() owns the transaction so a reuse revocation commits before
  // its 401 propagates (an outer rollback would undo the family revocation).
  public TokenResponse refresh(RefreshRequest request) {
    RefreshTokenService.IssuedRefresh refresh = refreshTokens.rotate(request.refreshToken());
    UserAccount account =
        users
            .findById(refresh.userId())
            .orElseThrow(
                () -> AuthException.unauthorized("INVALID_REFRESH", "Oturum yenilenemedi."));
    AccessTokenService.IssuedAccessToken access =
        accessTokens.issue(account.id(), refresh.sessionId());
    return response(access, refresh, account);
  }

  @Transactional
  public void logout(UUID userId, UUID sessionId) {
    refreshTokens.revokeForSession(userId, sessionId);
    log.info("Session logged out");
  }

  public AccountResponse account(UUID userId) {
    UserAccount account =
        users
            .findById(userId)
            .orElseThrow(() -> AuthException.unauthorized("UNAUTHORIZED", "Hesap yok."));
    return new AccountResponse(account.email(), account.username());
  }

  @Transactional
  public void deleteAccount(UUID userId) {
    UserAccount account =
        users
            .findById(userId)
            .orElseThrow(() -> AuthException.unauthorized("UNAUTHORIZED", "Hesap yok."));
    users.delete(account.id());
    log.info("Account deleted");
  }

  private TokenResponse issue(UUID userId) {
    RefreshTokenService.IssuedRefresh refresh = refreshTokens.create(userId);
    AccessTokenService.IssuedAccessToken access = accessTokens.issue(userId, refresh.sessionId());
    UserAccount account =
        users
            .findById(userId)
            .orElseThrow(() -> AuthException.unauthorized("UNAUTHORIZED", "Hesap yok."));
    return response(access, refresh, account);
  }

  private TokenResponse response(
      AccessTokenService.IssuedAccessToken access,
      RefreshTokenService.IssuedRefresh refresh,
      UserAccount account) {
    return new TokenResponse(
        access.value(),
        refresh.token(),
        "Bearer",
        access.expiresInSeconds(),
        new AccountResponse(account.email(), account.username()));
  }

  private static AuthException invalidCredentials() {
    return AuthException.unauthorized(
        "INVALID_CREDENTIALS", "E-posta/kullanıcı adı veya parola hatalı.");
  }
}
