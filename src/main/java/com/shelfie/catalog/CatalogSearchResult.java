package com.shelfie.catalog;

import java.util.List;

public record CatalogSearchResult(List<CatalogItem> items, List<String> warnings) {}
