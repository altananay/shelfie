package com.shelfie.lists;

import com.shelfie.catalog.CatalogType;
import com.shelfie.library.LibraryDtos.LibraryItem;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.util.List;
import java.util.UUID;

public final class ListsDtos {

  private ListsDtos() {}

  public record ListCount(String mediaType, long count) {}

  public record ListsOverview(List<ListCount> rated, List<ListCount> planned) {}

  public record RankedEntry(int position, LibraryItem item) {}

  public record RankedList(CatalogType mediaType, int capacity, List<RankedEntry> entries) {}

  public record RankedOrderRequest(@NotNull @Size(max = 10) List<UUID> entryIds) {}
}
