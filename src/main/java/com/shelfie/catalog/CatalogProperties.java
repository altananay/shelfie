package com.shelfie.catalog;

import java.time.Duration;
import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties("shelfie.catalog")
public record CatalogProperties(
    String tmdbAccessToken,
    String tmdbApiKey,
    String rawgApiKey,
    String openLibraryUserAgent,
    Duration timeout,
    String tmdbBaseUrl,
    String openLibraryBaseUrl,
    String rawgBaseUrl) {}
