package com.shelfie.lists;

import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

@RestControllerAdvice
public class ListsExceptionHandler {

  @ExceptionHandler(RankedListValidationException.class)
  public ResponseEntity<ProblemDetail> validation(RankedListValidationException exception) {
    return problem(HttpStatus.BAD_REQUEST, "VALIDATION_FAILED", exception.getMessage());
  }

  @ExceptionHandler(RankedListConflictException.class)
  public ResponseEntity<ProblemDetail> conflict(RankedListConflictException exception) {
    return problem(HttpStatus.CONFLICT, "RANKED_LIST_CONFLICT", exception.getMessage());
  }

  @ExceptionHandler(RankedListNotFoundException.class)
  public ResponseEntity<ProblemDetail> notFound(RankedListNotFoundException exception) {
    return problem(HttpStatus.NOT_FOUND, "NOT_FOUND", exception.getMessage());
  }

  private static ResponseEntity<ProblemDetail> problem(
      HttpStatus status, String code, String detail) {
    ProblemDetail problem = ProblemDetail.forStatusAndDetail(status, detail);
    problem.setTitle(status.getReasonPhrase());
    problem.setProperty("code", code);
    return ResponseEntity.status(status).body(problem);
  }
}
