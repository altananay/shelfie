package com.shelfie.lists;

import com.shelfie.library.LibraryCounts;
import com.shelfie.library.LibraryService;
import com.shelfie.lists.ListsDtos.ListCount;
import com.shelfie.lists.ListsDtos.ListsOverview;
import java.util.List;
import java.util.UUID;
import org.springframework.stereotype.Service;

@Service
public class ListsService {

  private final LibraryService library;

  public ListsService(LibraryService library) {
    this.library = library;
  }

  public ListsOverview overview(UUID userId) {
    LibraryCounts counts = library.counts(userId);
    return new ListsOverview(toCounts(counts.rated()), toCounts(counts.planned()));
  }

  private static List<ListCount> toCounts(List<LibraryCounts.TypeCount> counts) {
    return counts.stream().map(count -> new ListCount(count.mediaType(), count.count())).toList();
  }
}
