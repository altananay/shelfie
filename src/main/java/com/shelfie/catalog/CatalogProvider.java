package com.shelfie.catalog;

import java.util.List;
import java.util.Set;

public interface CatalogProvider {
  Provider provider();

  Set<CatalogType> supportedTypes();

  List<CatalogItem> search(String query, CatalogType type, int limit);

  ProviderDetails details(CatalogType type, String externalId);
}
