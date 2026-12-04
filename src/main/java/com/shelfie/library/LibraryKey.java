package com.shelfie.library;

import com.shelfie.catalog.CatalogType;
import com.shelfie.catalog.Provider;

public record LibraryKey(Provider provider, CatalogType mediaType, String externalId) {}
