package com.shelfie.accounts.auth;

import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class AuthExceptionHandler {

  @ExceptionHandler(AuthException.class)
  public org.springframework.http.ResponseEntity<ProblemDetail> handle(AuthException exception) {
    ProblemDetail problem =
        ProblemDetail.forStatusAndDetail(exception.status(), exception.getMessage());
    problem.setTitle(exception.status().getReasonPhrase());
    problem.setProperty("code", exception.code());

    org.springframework.http.ResponseEntity.BodyBuilder builder =
        org.springframework.http.ResponseEntity.status(exception.status());
    if (exception.retryAfterSeconds() != null) {
      builder.header(HttpHeaders.RETRY_AFTER, exception.retryAfterSeconds().toString());
    }
    return builder.body(problem);
  }

  @ExceptionHandler(MethodArgumentNotValidException.class)
  public org.springframework.http.ResponseEntity<ProblemDetail> handleValidation(
      MethodArgumentNotValidException exception) {
    ProblemDetail problem =
        ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST, "İstek doğrulanamadı.");
    problem.setTitle("Bad Request");
    problem.setProperty("code", "VALIDATION_FAILED");
    problem.setProperty(
        "errors",
        exception.getBindingResult().getFieldErrors().stream()
            .map(error -> java.util.Map.of("field", error.getField(), "code", "INVALID"))
            .toList());
    return org.springframework.http.ResponseEntity.badRequest().body(problem);
  }

  @ExceptionHandler(HttpMessageNotReadableException.class)
  public org.springframework.http.ResponseEntity<ProblemDetail> handleUnreadable(
      HttpMessageNotReadableException exception) {
    ProblemDetail problem =
        ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST, "İstek gövdesi okunamadı.");
    problem.setTitle("Bad Request");
    problem.setProperty("code", "INVALID_REQUEST");
    return org.springframework.http.ResponseEntity.badRequest().body(problem);
  }
}
