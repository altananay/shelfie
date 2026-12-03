package com.shelfie.accounts.auth;

import org.springframework.http.HttpStatus;

public class AuthException extends RuntimeException {

  private final HttpStatus status;
  private final String code;
  private final Long retryAfterSeconds;

  private AuthException(HttpStatus status, String code, String detail, Long retryAfterSeconds) {
    super(detail);
    this.status = status;
    this.code = code;
    this.retryAfterSeconds = retryAfterSeconds;
  }

  public static AuthException unauthorized(String code, String detail) {
    return new AuthException(HttpStatus.UNAUTHORIZED, code, detail, null);
  }

  public static AuthException badRequest(String code, String detail) {
    return new AuthException(HttpStatus.BAD_REQUEST, code, detail, null);
  }

  public static AuthException conflict(String code, String detail) {
    return new AuthException(HttpStatus.CONFLICT, code, detail, null);
  }

  public static AuthException tooManyRequests(String code, String detail, long retryAfterSeconds) {
    return new AuthException(
        HttpStatus.TOO_MANY_REQUESTS, code, detail, Math.max(1, retryAfterSeconds));
  }

  public HttpStatus status() {
    return status;
  }

  public String code() {
    return code;
  }

  public Long retryAfterSeconds() {
    return retryAfterSeconds;
  }
}
