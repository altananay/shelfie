package com.shelfie.catalog;

public record CatalogItem(
    Provider provider,
    CatalogType mediaType,
    String externalId,
    String title,
    Integer year,
    String creator,
    String coverUrl) {}
