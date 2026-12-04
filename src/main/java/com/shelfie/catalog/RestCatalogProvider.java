package com.shelfie.catalog;

import java.net.http.HttpClient;
import java.time.Duration;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.web.client.RestClient;
import tools.jackson.databind.JsonNode;

abstract class RestCatalogProvider implements CatalogProvider {

  protected final RestClient client;
  protected final Duration timeout;

  protected RestCatalogProvider(
      String baseUrl, String userAgent, Duration timeout, String authorization) {
    this.timeout = timeout == null ? Duration.ofSeconds(4) : timeout;
    HttpClient httpClient = HttpClient.newBuilder().connectTimeout(this.timeout).build();
    JdkClientHttpRequestFactory requestFactory = new JdkClientHttpRequestFactory(httpClient);
    requestFactory.setReadTimeout(this.timeout);
    RestClient.Builder builder =
        RestClient.builder()
            .baseUrl(baseUrl)
            .requestFactory(requestFactory)
            .defaultHeader("User-Agent", userAgent);
    if (authorization != null && !authorization.isBlank()) {
      builder.defaultHeader("Authorization", authorization);
    }
    this.client = builder.build();
  }

  protected JsonNode get(
      String path,
      java.util.function.Function<org.springframework.web.util.UriBuilder, java.net.URI> uri) {
    return client.get().uri(uri).retrieve().body(JsonNode.class);
  }

  protected static String text(JsonNode node, String field) {
    if (node == null) {
      return null;
    }
    JsonNode value = node.get(field);
    return value == null || value.isNull() ? null : value.asText();
  }

  protected static Integer year(String date) {
    if (date == null || date.length() < 4) {
      return null;
    }
    try {
      return Integer.valueOf(date.substring(0, 4));
    } catch (NumberFormatException exception) {
      return null;
    }
  }

  protected static String nullIfBlank(String value) {
    return value == null || value.isBlank() ? null : value;
  }
}
