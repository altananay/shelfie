package com.shelfie.library;

import com.shelfie.catalog.CatalogValidationException;
import com.shelfie.catalog.ProviderException;
import com.shelfie.catalog.ProviderNotFoundException;
import com.shelfie.catalog.ProviderUnavailableException;
import com.shelfie.ratings.RatingPointConflictException;
import com.shelfie.ratings.RatingPointValidationException;
import com.shelfie.ratings.RatingValidationException;
import jakarta.validation.ConstraintViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.MissingServletRequestParameterException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;

@RestControllerAdvice
public class LibraryExceptionHandler {

  @ExceptionHandler(ProviderUnavailableException.class)
  public ResponseEntity<ProblemDetail> providerUnavailable(ProviderUnavailableException exception) {
    return problem(HttpStatus.SERVICE_UNAVAILABLE, "PROVIDER_UNAVAILABLE", exception.getMessage());
  }

  @ExceptionHandler(ProviderNotFoundException.class)
  public ResponseEntity<ProblemDetail> providerNotFound(ProviderNotFoundException exception) {
    return problem(HttpStatus.NOT_FOUND, "NOT_FOUND", "Katalog kaydı bulunamadı.");
  }

  @ExceptionHandler(ProviderException.class)
  public ResponseEntity<ProblemDetail> providerFailure(ProviderException exception) {
    return problem(
        HttpStatus.SERVICE_UNAVAILABLE, "PROVIDER_UNAVAILABLE", "Sağlayıcıya ulaşılamadı.");
  }

  @ExceptionHandler(RatingValidationException.class)
  public ResponseEntity<ProblemDetail> ratingValidation(RatingValidationException exception) {
    return problem(HttpStatus.BAD_REQUEST, "VALIDATION_FAILED", exception.getMessage());
  }

  @ExceptionHandler(RatingPointValidationException.class)
  public ResponseEntity<ProblemDetail> pointValidation(RatingPointValidationException exception) {
    return problem(HttpStatus.BAD_REQUEST, "VALIDATION_FAILED", exception.getMessage());
  }

  @ExceptionHandler(RatingPointConflictException.class)
  public ResponseEntity<ProblemDetail> pointConflict(RatingPointConflictException exception) {
    return problem(HttpStatus.CONFLICT, "RATING_POINT_EXISTS", exception.getMessage());
  }

  @ExceptionHandler(CatalogValidationException.class)
  public ResponseEntity<ProblemDetail> validation(CatalogValidationException exception) {
    return problem(HttpStatus.BAD_REQUEST, "VALIDATION_FAILED", exception.getMessage());
  }

  @ExceptionHandler(LibraryEntryExistsException.class)
  public ResponseEntity<ProblemDetail> exists(LibraryEntryExistsException exception) {
    return problem(HttpStatus.CONFLICT, "LIBRARY_ENTRY_EXISTS", exception.getMessage());
  }

  @ExceptionHandler(LibraryNotFoundException.class)
  public ResponseEntity<ProblemDetail> notFound(LibraryNotFoundException exception) {
    return problem(HttpStatus.NOT_FOUND, "NOT_FOUND", exception.getMessage());
  }

  @ExceptionHandler(LibraryUnauthorizedException.class)
  public ResponseEntity<ProblemDetail> unauthorized(LibraryUnauthorizedException exception) {
    return problem(HttpStatus.UNAUTHORIZED, "UNAUTHORIZED", exception.getMessage());
  }

  @ExceptionHandler(MethodArgumentTypeMismatchException.class)
  public ResponseEntity<ProblemDetail> typeMismatch(MethodArgumentTypeMismatchException exception) {
    return problem(HttpStatus.BAD_REQUEST, "INVALID_REQUEST", "Geçersiz istek parametresi.");
  }

  @ExceptionHandler(ConstraintViolationException.class)
  public ResponseEntity<ProblemDetail> constraint(ConstraintViolationException exception) {
    return problem(HttpStatus.BAD_REQUEST, "VALIDATION_FAILED", "İstek doğrulanamadı.");
  }

  @ExceptionHandler(MissingServletRequestParameterException.class)
  public ResponseEntity<ProblemDetail> missingParameter(
      MissingServletRequestParameterException exception) {
    return problem(HttpStatus.BAD_REQUEST, "INVALID_REQUEST", "Zorunlu parametre eksik.");
  }

  private static ResponseEntity<ProblemDetail> problem(
      HttpStatus status, String code, String detail) {
    ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
    problem.setTitle(status.getReasonPhrase());
    problem.setProperty("code", code);
    return ResponseEntity.status(status).body(problem);
  }
}
