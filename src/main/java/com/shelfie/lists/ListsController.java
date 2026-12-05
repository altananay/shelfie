package com.shelfie.lists;

import com.shelfie.library.LibraryService;
import com.shelfie.lists.ListsDtos.ListsOverview;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/v1/lists")
public class ListsController {

  private final ListsService listsService;

  public ListsController(ListsService listsService) {
    this.listsService = listsService;
  }

  @GetMapping("/overview")
  public ListsOverview overview(@AuthenticationPrincipal Jwt jwt) {
    return listsService.overview(LibraryService.userId(jwt));
  }
}
