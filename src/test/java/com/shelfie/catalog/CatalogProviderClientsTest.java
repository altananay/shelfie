package com.shelfie.catalog;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.sun.net.httpserver.HttpServer;
import java.net.InetSocketAddress;
import java.time.Duration;
import java.util.List;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;

@Tag("unit")
class CatalogProviderClientsTest {

  @Test
  void tmdbSearchAndDetailsAreNormalized() throws Exception {
    try (ProviderHttpServer server =
        new ProviderHttpServer((path, query) -> {
          if (path.endsWith("/search/movie")) {
            assertThat(query).contains("query=matrix").contains("language=tr-TR");
            return """
            {"results":[{"id":603,"title":"The Matrix","release_date":"1999-03-31",
            "poster_path":"/matrix.jpg"}]}
            """;
          }
          if (path.endsWith("/movie/603")) {
            return """
            {"id":603,"title":"The Matrix","release_date":"1999-03-31",
             "poster_path":"/matrix.jpg",
             "credits":{"crew":[{"job":"Director","name":"Lana Wachowski"}]}}
            """;
          }
          return "{}";
        })) {
      TmdbProviderClient client =
          new TmdbProviderClient(
              properties(server.baseUrl()), credentials("token", null, "Shelfie test"));
      List<CatalogItem> items = client.search("matrix", CatalogType.MOVIE, 10);
      assertThat(items).hasSize(1);
      assertThat(items.get(0).externalId()).isEqualTo("603");
      assertThat(items.get(0).year()).isEqualTo(1999);
      assertThat(items.get(0).coverUrl()).contains("image.tmdb.org");

      ProviderDetails details = client.details(CatalogType.MOVIE, "603");
      assertThat(details.item().creator()).isEqualTo("Lana Wachowski");
      assertThat(details.metadataJson()).contains("The Matrix");
    }
  }

  @Test
  void openLibrarySearchAndDetailsAreNormalized() throws Exception {
    try (ProviderHttpServer server =
        new ProviderHttpServer((path, query) -> {
          assertThat(path).isEqualTo("/search.json");
          return """
          {"docs":[{"key":"/works/OL1W","title":"Dune",
          "author_name":["Frank Herbert"],"first_publish_year":1965,
          "cover_i":42}]}
          """;
        })) {
      OpenLibraryProviderClient client =
          new OpenLibraryProviderClient(
              properties(server.baseUrl()), credentials(null, null, "Shelfie test"));
      List<CatalogItem> items = client.search("dune", CatalogType.BOOK, 10);
      assertThat(items.get(0).externalId()).isEqualTo("/works/OL1W");
      assertThat(items.get(0).creator()).isEqualTo("Frank Herbert");
      assertThat(items.get(0).coverUrl()).contains("covers.openlibrary.org");
      assertThat(server.lastUserAgent()).isEqualTo("Shelfie test");

      ProviderDetails details = client.details(CatalogType.BOOK, "/works/OL1W");
      assertThat(details.item().title()).isEqualTo("Dune");
      assertThat(details.item().creator()).isEqualTo("Frank Herbert");
    }
  }

  @Test
  void tmdbTvSearchAndDetailsAreNormalized() throws Exception {
    try (ProviderHttpServer server =
        new ProviderHttpServer((path, query) -> {
          if (path.endsWith("/search/tv")) {
            return """
            {"results":[{"id":1396,"name":"Breaking Bad","first_air_date":"2008-01-20",
            "poster_path":"/bb.jpg"}]}
            """;
          }
          if (path.endsWith("/tv/1396")) {
            return """
            {"id":1396,"name":"Breaking Bad","first_air_date":"2008-01-20",
             "poster_path":"/bb.jpg","created_by":[{"name":"Vince Gilligan"}]}
            """;
          }
          return "{}";
        })) {
      TmdbProviderClient client =
          new TmdbProviderClient(
              properties(server.baseUrl()), credentials("token", null, "Shelfie test"));
      List<CatalogItem> items = client.search("breaking", CatalogType.TV, 10);
      assertThat(items.get(0).mediaType()).isEqualTo(CatalogType.TV);
      assertThat(items.get(0).title()).isEqualTo("Breaking Bad");
      ProviderDetails details = client.details(CatalogType.TV, "1396");
      assertThat(details.item().creator()).isEqualTo("Vince Gilligan");
    }
  }

  @Test
  void rawgSearchAndMissingKeyBehave() throws Exception {
    try (ProviderHttpServer server =
        new ProviderHttpServer((path, query) -> {
          if (path.equals("/games/3328")) {
            return """
            {"id":3328,"name":"The Witcher 3","released":"2015-05-19",
             "background_image":"https://img/rawg.jpg",
             "developers":[{"name":"CD Projekt Red"}]}
            """;
          }
          return """
          {"results":[{"id":3328,"name":"The Witcher 3","released":"2015-05-19",
          "background_image":"https://img/rawg.jpg"}]}
          """;
        })) {
      RawgProviderClient client =
          new RawgProviderClient(properties(server.baseUrl()), credentials(null, "rawg-key", null));
      List<CatalogItem> items = client.search("witcher", CatalogType.GAME, 10);
      assertThat(items.get(0).title()).isEqualTo("The Witcher 3");
      assertThat(items.get(0).year()).isEqualTo(2015);
      ProviderDetails details = client.details(CatalogType.GAME, "3328");
      assertThat(details.item().creator()).isEqualTo("CD Projekt Red");
    }

    RawgProviderClient withoutKey =
        new RawgProviderClient(properties("http://127.0.0.1:1"), credentials(null, null, null));
    assertThatThrownBy(() -> withoutKey.search("witcher", CatalogType.GAME, 10))
        .isInstanceOf(ProviderException.class)
        .hasMessageContaining("anahtarı");
  }

  @Test
  void mapsProvider404ToNotFound() throws Exception {
    HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
    server.createContext(
        "/",
        exchange -> {
          exchange.sendResponseHeaders(404, -1);
          exchange.close();
        });
    server.start();
    try {
      TmdbProviderClient client =
          new TmdbProviderClient(
              properties("http://127.0.0.1:" + server.getAddress().getPort()),
              credentials("token", null, "Shelfie test"));
      org.assertj.core.api.Assertions.assertThatThrownBy(
              () -> client.details(CatalogType.MOVIE, "missing"))
          .isInstanceOf(ProviderNotFoundException.class);
    } finally {
      server.stop(0);
    }
  }

  @Test
  void mapsProvider503ToUnavailableError() throws Exception {
    HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
    server.createContext(
        "/",
        exchange -> {
          exchange.sendResponseHeaders(503, -1);
          exchange.close();
        });
    server.start();
    try {
      TmdbProviderClient client =
          new TmdbProviderClient(
              properties("http://127.0.0.1:" + server.getAddress().getPort()),
              credentials("token", null, "Shelfie test"));
      org.assertj.core.api.Assertions.assertThatThrownBy(
              () -> client.search("matrix", CatalogType.MOVIE, 10))
          .isInstanceOf(ProviderException.class)
          .isNotInstanceOf(ProviderNotFoundException.class);
    } finally {
      server.stop(0);
    }
  }

  @Test
  void openLibraryRejectsAResultWithADifferentKey() throws Exception {
    try (ProviderHttpServer server =
        new ProviderHttpServer((path, query) ->
            """
            {"docs":[{"key":"/works/OTHER","title":"Dune","first_publish_year":1965}]}
            """)) {
      OpenLibraryProviderClient client =
          new OpenLibraryProviderClient(
              properties(server.baseUrl()), credentials(null, null, "Shelfie test"));
      org.assertj.core.api.Assertions.assertThatThrownBy(
              () -> client.details(CatalogType.BOOK, "/works/OL1W"))
          .isInstanceOf(ProviderNotFoundException.class);
    }
  }

  @Test
  void rawgFailureDoesNotLeakTheKey() {
    RawgProviderClient client =
        new RawgProviderClient(
            properties("http://127.0.0.1:1"), credentials(null, "super-secret", null));
    org.assertj.core.api.Assertions.assertThatThrownBy(
            () -> client.search("witcher", CatalogType.GAME, 10))
        .isInstanceOf(ProviderException.class)
        .hasMessageNotContaining("super-secret");
  }

  @Test
  void openLibraryRejectsAnInvalidWorkIdBeforeSearching() {
    OpenLibraryProviderClient client =
        new OpenLibraryProviderClient(
            properties("http://127.0.0.1:1"), credentials(null, null, "Shelfie test"));
    org.assertj.core.api.Assertions.assertThatThrownBy(
            () -> client.details(CatalogType.BOOK, "bad;drop"))
        .isInstanceOf(ProviderNotFoundException.class);
  }

  private static CatalogProperties properties(String baseUrl) {
    return new CatalogProperties(Duration.ofSeconds(2), baseUrl, baseUrl, baseUrl);
  }

  private static CatalogCredentials credentials(String token, String rawgKey, String userAgent) {
    return new CatalogCredentials() {
      @Override
      public String tmdbAccessToken() {
        return token;
      }

      @Override
      public String rawgApiKey() {
        return rawgKey;
      }

      @Override
      public String openLibraryUserAgent() {
        return userAgent == null ? "Shelfie test" : userAgent;
      }
    };
  }
}
