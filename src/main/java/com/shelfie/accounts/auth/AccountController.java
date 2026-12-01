package com.shelfie.accounts.auth;

import com.shelfie.accounts.auth.AuthDtos.AccountResponse;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/v1/account")
public class AccountController {

  private final AuthService authService;

  public AccountController(AuthService authService) {
    this.authService = authService;
  }

  @GetMapping
  public AccountResponse account(@AuthenticationPrincipal Jwt jwt) {
    return authService.account(AuthController.userId(jwt));
  }

  @DeleteMapping
  public ResponseEntity<Void> delete(@AuthenticationPrincipal Jwt jwt) {
    authService.deleteAccount(AuthController.userId(jwt));
    return ResponseEntity.noContent().build();
  }
}
