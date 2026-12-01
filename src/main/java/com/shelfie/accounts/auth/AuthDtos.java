package com.shelfie.accounts.auth;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public final class AuthDtos {

  private AuthDtos() {}

  public record SetupRequest(
      @NotBlank @Size(max = 254) String email,
      @NotBlank @Size(min = 3, max = 30) String username,
      @NotBlank @Size(min = 8, max = 128) String password) {}

  public record LoginRequest(@NotBlank String identifier, @NotBlank String password) {}

  public record RefreshRequest(@NotBlank String refreshToken) {}

  public record AccountResponse(String email, String username) {}

  public record StatusResponse(boolean accountExists) {}

  public record TokenResponse(
      String accessToken,
      String refreshToken,
      String tokenType,
      long expiresIn,
      AccountResponse account) {}
}
