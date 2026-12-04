package com.shelfie.catalog;

import java.util.ArrayList;
import java.util.EnumSet;
import java.util.List;
import java.util.Set;
import org.springframework.stereotype.Component;
import tools.jackson.databind.JsonNode;

@Component
class TmdbProviderClient extends RestCatalogProvider {

  private static final String IMAGE_BASE = "https://image.tmdb.org/t/p/w500";

  private final CatalogProperties properties;

  TmdbProviderClient(CatalogProperties properties) {
    super(
        properties.tmdbBaseUrl(),
        "Shelfie/0.1",
        properties.timeout(),
        properties.tmdbAccessToken() == null || properties.tmdbAccessToken().isBlank()
            ? null
            : "Bearer " + properties.tmdbAccessToken());
    this.properties = properties;
  }

  @Override
  public Provider provider() {
    return Provider.TMDB;
  }

  @Override
  public Set<CatalogType> supportedTypes() {
    return EnumSet.of(CatalogType.MOVIE, CatalogType.TV);
  }

  @Override
  public List<CatalogItem> search(String query, CatalogType type, int limit) {
    requireCredentials();
    if (type != CatalogType.MOVIE && type != CatalogType.TV) {
      throw new ProviderException("TMDB yalnız film ve dizi destekler.");
    }
    try {
      JsonNode response =
          client
              .get()
              .uri(builder -> {
                return builder
                    .path("/search/" + (type == CatalogType.MOVIE ? "movie" : "tv"))
                    .queryParam("query", query)
                    .queryParam("language", "tr-TR")
                    .queryParam("page", 1)
                    .queryParam("include_adult", false)
                    .build();
              })
              .retrieve()
              .body(JsonNode.class);

      List<CatalogItem> items = new ArrayList<>();
      JsonNode results = response == null ? null : response.get("results");
      if (results != null) {
        for (JsonNode node : results) {
          if (items.size() >= limit) {
            break;
          }
          CatalogItem item = toItem(node, type);
          if (item != null) {
            items.add(item);
          }
        }
      }
      return items;
    } catch (ProviderException exception) {
      throw exception;
    } catch (org.springframework.web.client.RestClientResponseException exception) {
      throw providerFailure(exception, "TMDB");
    } catch (RuntimeException exception) {
      throw new ProviderException("TMDB isteği başarısız.");
    }
  }

  @Override
  public ProviderDetails details(CatalogType type, String externalId) {
    requireCredentials();
    if (type != CatalogType.MOVIE && type != CatalogType.TV) {
      throw new ProviderException("TMDB yalnız film ve dizi destekler.");
    }
    try {
      JsonNode node =
          client
              .get()
              .uri(builder -> {
                return builder
                    .path("/" + (type == CatalogType.MOVIE ? "movie" : "tv") + "/{id}")
                    .queryParam("language", "tr-TR")
                    .queryParam("append_to_response", "credits")
                    .build(externalId);
              })
              .retrieve()
              .body(JsonNode.class);
      if (node == null) {
        throw new ProviderException("TMDB kaydı bulunamadı.");
      }
      return new ProviderDetails(toItem(node, type), node.toString());
    } catch (ProviderException exception) {
      throw exception;
    } catch (org.springframework.web.client.RestClientResponseException exception) {
      throw providerFailure(exception, "TMDB");
    } catch (RuntimeException exception) {
      throw new ProviderException("TMDB isteği başarısız.");
    }
  }

  private CatalogItem toItem(JsonNode node, CatalogType type) {
    String id = text(node, "id");
    String title = type == CatalogType.MOVIE ? text(node, "title") : text(node, "name");
    if (id == null || title == null) {
      return null;
    }
    String date =
        type == CatalogType.MOVIE ? text(node, "release_date") : text(node, "first_air_date");
    String poster = text(node, "poster_path");
    String creator = null;
    if (type == CatalogType.MOVIE) {
      JsonNode crew = node.path("credits").path("crew");
      for (JsonNode member : crew) {
        if ("Director".equals(text(member, "job"))) {
          creator = text(member, "name");
          break;
        }
      }
    } else {
      JsonNode createdBy = node.path("created_by");
      if (createdBy.isArray() && !createdBy.isEmpty()) {
        creator = text(createdBy.get(0), "name");
      }
    }
    return new CatalogItem(
        Provider.TMDB,
        type,
        id,
        title,
        year(date),
        creator,
        poster == null ? null : IMAGE_BASE + poster);
  }

  private void requireCredentials() {
    if (isBlank(properties.tmdbAccessToken())) {
      throw new ProviderException("TMDB access token tanımlı değil.");
    }
  }

  private static boolean isBlank(String value) {
    return value == null || value.isBlank();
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
