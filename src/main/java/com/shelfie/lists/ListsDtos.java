package com.shelfie.lists;

import java.util.List;

public final class ListsDtos {

  private ListsDtos() {}

  public record ListCount(String mediaType, long count) {}

  public record ListsOverview(List<ListCount> rated, List<ListCount> planned) {}
}
