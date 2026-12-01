package com.shelfie.accounts.auth;

import com.shelfie.accounts.auth.AuthDtos.LoginRequest;
import com.shelfie.accounts.auth.AuthDtos.RefreshRequest;
import com.shelfie.accounts.auth.AuthDtos.SetupRequest;
import com.shelfie.accounts.auth.AuthDtos.StatusResponse;
import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/v1/auth")
public class AuthController {

  private final AuthService authService;

  public AuthController(AuthService authService) {
    this.authService = authService;
  }

  @GetMapping("/status")
  public StatusResponse status() {
    return authService.status();
  }

  @PostMapping("/setup")
  public ResponseEntity<TokenResponse> setup(@Valid @RequestBody SetupRequest request) {
    return ResponseEntity.status(HttpStatus.CREATED).body(authService.setup(request));
  }

  @PostMapping("/login")
  public TokenResponse login(
      @Valid @RequestBody LoginRequest request, HttpServletRequest httpRequest) {
    return authService.login(request, httpRequest.getRemoteAddr());
  }

  @PostMapping("/refresh")
  public TokenResponse refresh(@Valid @RequestBody RefreshRequest request) {
    return authService.refresh(request);
  }

  @PostMapping("/logout")
  public ResponseEntity<Void> logout(@AuthenticationPrincipal Jwt jwt) {
    authService.logout(userId(jwt), sessionId(jwt));
    return ResponseEntity.noContent().build();
  }

  static UUID userId(Jwt jwt) {
    try {
      return UUID.fromString(jwt.getSubject());
    } catch (RuntimeException exception) {
      throw AuthException.unauthorized("UNAUTHORIZED", "Oturum bilgisi geçersiz.");
    }
  }

  static UUID sessionId(Jwt jwt) {
    String sid = jwt.getClaimAsString("sid");
    if (sid == null) {
      throw AuthException.unauthorized("UNAUTHORIZED", "Oturum bilgisi yok.");
    }
    try {
      return UUID.fromString(sid);
    } catch (RuntimeException exception) {
      throw AuthException.unauthorized("UNAUTHORIZED", "Oturum bilgisi geçersiz.");
    }
  }
}
