package com.shelfie.library;

import java.util.List;

public record LibraryCounts(List<TypeCount> rated, List<TypeCount> planned) {

  public record TypeCount(String mediaType, long count) {}
}
