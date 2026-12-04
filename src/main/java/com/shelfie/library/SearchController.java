package com.shelfie.library;

import com.shelfie.library.LibraryDtos.SearchResponse;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/v1/search")
public class SearchController {

  private final LibraryService libraryService;

  public SearchController(LibraryService libraryService) {
    this.libraryService = libraryService;
  }

  @GetMapping
  public SearchResponse search(
      @AuthenticationPrincipal Jwt jwt,
      @RequestParam String q,
      @RequestParam(defaultValue = "all") String type,
      @RequestParam(defaultValue = "20") int limit) {
    return libraryService.search(LibraryService.userId(jwt), q, type, limit);
  }
}
