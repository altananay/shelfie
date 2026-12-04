package com.shelfie.catalog;

import java.util.ArrayList;
import java.util.EnumSet;
import java.util.List;
import java.util.Set;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;

@Component
class OpenLibraryProviderClient extends RestCatalogProvider {

  private static final String COVER_BASE = "https://covers.openlibrary.org/b/id/";

  private final CatalogProperties properties;

  OpenLibraryProviderClient(CatalogProperties properties) {
    super(
        properties.openLibraryBaseUrl(),
        properties.openLibraryUserAgent() == null
            ? "Shelfie/0.1 (personal catalog)"
            : properties.openLibraryUserAgent(),
        properties.timeout(),
        null);
    this.properties = properties;
  }

  @Override
  public Provider provider() {
    return Provider.OPEN_LIBRARY;
  }

  @Override
  public Set<CatalogType> supportedTypes() {
    return EnumSet.of(CatalogType.BOOK);
  }

  @Override
  public List<CatalogItem> search(String query, CatalogType type, int limit) {
    if (type != CatalogType.BOOK) {
      throw new ProviderException("Open Library yalnız kitap destekler.");
    }
    try {
      JsonNode response = searchDocs(query, limit);
      List<CatalogItem> items = new ArrayList<>();
      JsonNode docs = response == null ? null : response.get("docs");
      if (docs != null) {
        for (JsonNode node : docs) {
          if (items.size() >= limit) {
            break;
          }
          CatalogItem item = toItem(node);
          if (item != null) {
            items.add(item);
          }
        }
      }
      return items;
    } catch (ProviderException exception) {
      throw exception;
    } catch (org.springframework.web.client.RestClientResponseException exception) {
      throw providerFailure(exception, "Open Library");
    } catch (RuntimeException exception) {
      throw new ProviderException("Open Library isteği başarısız.");
    }
  }

  @Override
  public ProviderDetails details(CatalogType type, String externalId) {
    if (type != CatalogType.BOOK) {
      throw new ProviderException("Open Library yalnız kitap destekler.");
    }
    if (externalId == null || !externalId.matches("^/works/[A-Za-z0-9]+$")) {
      throw new ProviderNotFoundException("Geçersiz kitap kimliği.");
    }
    try {
      JsonNode response = searchDocs("key:\"" + externalId + "\"", 1);
      JsonNode docs = response == null ? null : response.get("docs");
      if (docs == null || docs.isEmpty()) {
        throw new ProviderException("Kitap kaydı bulunamadı.");
      }
      JsonNode node = docs.get(0);
      if (!externalId.equals(text(node, "key"))) {
        throw new ProviderNotFoundException("Kitap kaydı eşleşmedi.");
      }
      CatalogItem item = toItem(node);
      if (item == null) {
        throw new ProviderException("Kitap kaydı eksik.");
      }
      return new ProviderDetails(item, node.toString());
    } catch (ProviderException exception) {
      throw exception;
    } catch (org.springframework.web.client.RestClientResponseException exception) {
      throw providerFailure(exception, "Open Library");
    } catch (RuntimeException exception) {
      throw new ProviderException("Open Library isteği başarısız.");
    }
  }

  private JsonNode searchDocs(String query, int limit) {
    return client
        .get()
        .uri(builder ->
            builder
                .path("/search.json")
                .queryParam("q", query)
                .queryParam("limit", limit)
                .queryParam(
                    "fields", "key,title,author_name,first_publish_year,cover_i,edition_count")
                .build())
        .retrieve()
        .body(JsonNode.class);
  }

  private CatalogItem toItem(JsonNode node) {
    String key = text(node, "key");
    String title = text(node, "title");
    if (key == null || title == null) {
      return null;
    }
    JsonNode authors = node.get("author_name");
    String creator =
        authors != null && authors.isArray() && !authors.isEmpty() ? authors.get(0).asText() : null;
    JsonNode cover = node.get("cover_i");
    String coverUrl =
        cover == null || cover.isNull() ? null : COVER_BASE + cover.asText() + "-M.jpg";
    return new CatalogItem(
        Provider.OPEN_LIBRARY,
        CatalogType.BOOK,
        key,
        title,
        node.has("first_publish_year") && !node.get("first_publish_year").isNull()
            ? node.get("first_publish_year").asInt()
            : null,
        creator,
        coverUrl);
  }

  private static ProviderException providerFailure(
      org.springframework.web.client.RestClientResponseException exception, String provider) {
    int status = exception.getStatusCode().value();
    if (status == 404 || status == 400) {
      return new ProviderNotFoundException(provider + " kaydı bulunamadı.");
    }
    return new ProviderException(provider + " isteği başarısız.");
  }
}
