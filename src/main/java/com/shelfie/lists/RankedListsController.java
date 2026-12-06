package com.shelfie.lists;

import com.shelfie.catalog.CatalogType;
import com.shelfie.library.LibraryService;
import com.shelfie.lists.ListsDtos.RankedList;
import com.shelfie.lists.ListsDtos.RankedOrderRequest;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/v1/lists/ranked")
public class RankedListsController {

  private final RankedListService rankedLists;

  public RankedListsController(RankedListService rankedLists) {
    this.rankedLists = rankedLists;
  }

  @GetMapping("/{mediaType}")
  public RankedList get(@AuthenticationPrincipal Jwt jwt, @PathVariable String mediaType) {
    return rankedLists.get(LibraryService.userId(jwt), parse(mediaType));
  }

  @PostMapping("/{mediaType}/entries/{entryId}")
  public RankedList add(
      @AuthenticationPrincipal Jwt jwt,
      @PathVariable String mediaType,
      @PathVariable UUID entryId) {
    return rankedLists.add(LibraryService.userId(jwt), parse(mediaType), entryId);
  }

  @DeleteMapping("/{mediaType}/entries/{entryId}")
  public RankedList remove(
      @AuthenticationPrincipal Jwt jwt,
      @PathVariable String mediaType,
      @PathVariable UUID entryId) {
    return rankedLists.remove(LibraryService.userId(jwt), parse(mediaType), entryId);
  }

  @PutMapping("/{mediaType}/order")
  public RankedList reorder(
      @AuthenticationPrincipal Jwt jwt,
      @PathVariable String mediaType,
      @Valid @RequestBody RankedOrderRequest request) {
    return rankedLists.reorder(LibraryService.userId(jwt), parse(mediaType), request.entryIds());
  }

  private static CatalogType parse(String value) {
    try {
      return CatalogType.from(value);
    } catch (IllegalArgumentException exception) {
      throw new RankedListValidationException("Geçersiz tür.");
    }
  }
}
