package com.shelfie.library;

import com.shelfie.library.LibraryDtos.AddPointRequest;
import com.shelfie.library.LibraryDtos.AddRequest;
import com.shelfie.library.LibraryDtos.LibraryDetail;
import com.shelfie.library.LibraryDtos.LibraryItem;
import com.shelfie.library.LibraryDtos.LibraryListResponse;
import com.shelfie.library.LibraryDtos.LibraryPoint;
import com.shelfie.library.LibraryDtos.UpdateDetailRequest;
import com.shelfie.library.LibraryDtos.UpdateStatusRequest;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/v1/library")
public class LibraryController {

  private final LibraryService libraryService;

  public LibraryController(LibraryService libraryService) {
    this.libraryService = libraryService;
  }

  @PostMapping
  public ResponseEntity<LibraryItem> add(
      @Valid @RequestBody AddRequest request, @AuthenticationPrincipal Jwt jwt) {
    return ResponseEntity.status(HttpStatus.CREATED)
        .body(libraryService.add(LibraryService.userId(jwt), request));
  }

  @GetMapping
  public LibraryListResponse list(
      @AuthenticationPrincipal Jwt jwt,
      @RequestParam(required = false) String type,
      @RequestParam(required = false) String status,
      @RequestParam(required = false) Boolean rated,
      @RequestParam(defaultValue = "added") String sort,
      @RequestParam(defaultValue = "0") int offset,
      @RequestParam(defaultValue = "50") int limit) {
    return libraryService.list(
        LibraryService.userId(jwt), type, status, rated, sort, offset, limit);
  }

  @GetMapping("/{id}")
  public LibraryDetail detail(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
    return libraryService.detail(LibraryService.userId(jwt), id);
  }

  @PutMapping("/{id}")
  public LibraryDetail updateDetail(
      @AuthenticationPrincipal Jwt jwt,
      @PathVariable UUID id,
      @Valid @RequestBody UpdateDetailRequest request) {
    return libraryService.updateDetail(
        LibraryService.userId(jwt), id, request.status(), request.rating(), request.review());
  }

  @PostMapping("/{id}/points")
  public LibraryPoint addPoint(
      @AuthenticationPrincipal Jwt jwt,
      @PathVariable UUID id,
      @Valid @RequestBody AddPointRequest request) {
    return libraryService.addPoint(LibraryService.userId(jwt), id, request.kind(), request.text());
  }

  @DeleteMapping("/{id}/points/{pointId}")
  public ResponseEntity<Void> deletePoint(
      @AuthenticationPrincipal Jwt jwt, @PathVariable UUID id, @PathVariable UUID pointId) {
    libraryService.deletePoint(LibraryService.userId(jwt), id, pointId);
    return ResponseEntity.noContent().build();
  }

  @PatchMapping("/{id}")
  public LibraryItem updateStatus(
      @AuthenticationPrincipal Jwt jwt,
      @PathVariable UUID id,
      @Valid @RequestBody UpdateStatusRequest request) {
    return libraryService.updateStatus(LibraryService.userId(jwt), id, request.status());
  }
}
