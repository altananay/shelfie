package com.shelfie.catalog;

import java.util.ArrayList;
import java.util.EnumSet;
import java.util.List;
import java.util.Set;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;

@Component
class RawgProviderClient extends RestCatalogProvider {

  private final CatalogProperties properties;

  RawgProviderClient(CatalogProperties properties) {
    super(properties.rawgBaseUrl(), "Shelfie/0.1", properties.timeout(), null);
    this.properties = properties;
  }

  @Override
  public Provider provider() {
    return Provider.RAWG;
  }

  @Override
  public Set<CatalogType> supportedTypes() {
    return EnumSet.of(CatalogType.GAME);
  }

  @Override
  public List<CatalogItem> search(String query, CatalogType type, int limit) {
    requireKey();
    if (type != CatalogType.GAME) {
      throw new ProviderException("RAWG yalnız oyun destekler.");
    }
    try {
      JsonNode response =
          client
              .get()
              .uri(builder ->
                  builder
                      .path("/games")
                      .queryParam("key", properties.rawgApiKey())
                      .queryParam("search", query)
                      .queryParam("page_size", limit)
                      .queryParam("search_precise", true)
                      .build())
              .retrieve()
              .body(JsonNode.class);
      List<CatalogItem> items = new ArrayList<>();
      JsonNode results = response == null ? null : response.get("results");
      if (results != null) {
        for (JsonNode node : results) {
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
      throw providerFailure(exception, "RAWG");
    } catch (RuntimeException exception) {
      throw new ProviderException("RAWG isteği başarısız.");
    }
  }

  @Override
  public ProviderDetails details(CatalogType type, String externalId) {
    requireKey();
    if (type != CatalogType.GAME) {
      throw new ProviderException("RAWG yalnız oyun destekler.");
    }
    try {
      JsonNode node =
          client
              .get()
              .uri(builder ->
                  builder
                      .path("/games/{id}")
                      .queryParam("key", properties.rawgApiKey())
                      .build(externalId))
              .retrieve()
              .body(JsonNode.class);
      if (node == null) {
        throw new ProviderException("Oyun kaydı bulunamadı.");
      }
      return new ProviderDetails(toItem(node), node.toString());
    } catch (ProviderException exception) {
      throw exception;
    } catch (org.springframework.web.client.RestClientResponseException exception) {
      throw providerFailure(exception, "RAWG");
    } catch (RuntimeException exception) {
      throw new ProviderException("RAWG isteği başarısız.");
    }
  }

  private CatalogItem toItem(JsonNode node) {
    String id = text(node, "id");
    String title = text(node, "name");
    if (id == null || title == null) {
      return null;
    }
    JsonNode developers = node.get("developers");
    String creator =
        developers != null && developers.isArray() && !developers.isEmpty()
            ? text(developers.get(0), "name")
            : null;
    return new CatalogItem(
        Provider.RAWG,
        CatalogType.GAME,
        id,
        title,
        year(text(node, "released")),
        creator,
        nullIfBlank(text(node, "background_image")));
  }

  private void requireKey() {
    if (properties.rawgApiKey() == null || properties.rawgApiKey().isBlank()) {
      throw new ProviderException("RAWG anahtarı tanımlı değil.");
    }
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
