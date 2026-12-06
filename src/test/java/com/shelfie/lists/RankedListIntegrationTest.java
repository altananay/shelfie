package com.shelfie.lists;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import com.shelfie.accounts.auth.AuthIntegrationTestSupport;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.UUID;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.MediaType;

@Tag("integration")
class RankedListIntegrationTest extends AuthIntegrationTestSupport {

  @org.springframework.beans.factory.annotation.Autowired RankedListService rankedLists;

  @Test
  void returnsAnEmptyCapacityTenList() throws Exception {
    TokenResponse tokens = setup();
    mockMvc
        .perform(get("/v1/lists/ranked/movie").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.mediaType").value("movie"))
        .andExpect(jsonPath("$.capacity").value(10))
        .andExpect(jsonPath("$.entries.length()").value(0));
  }

  @Test
  void addsEntriesAndRejectsDuplicatesWrongTypesAndUnknownEntries() throws Exception {
    TokenResponse tokens = setup();
    UUID userId = userId();
    UUID movie = seed(userId, "rank-movie", "movie");
    UUID book = seed(userId, "rank-book", "book");

    mockMvc
        .perform(
            post("/v1/lists/ranked/movie/entries/" + movie).header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.entries.length()").value(1))
        .andExpect(jsonPath("$.entries[0].position").value(0))
        .andExpect(jsonPath("$.entries[0].item.id").value(movie.toString()));

    mockMvc
        .perform(
            post("/v1/lists/ranked/movie/entries/" + movie).header("Authorization", bearer(tokens)))
        .andExpect(status().isConflict());

    mockMvc
        .perform(
            post("/v1/lists/ranked/movie/entries/" + book).header("Authorization", bearer(tokens)))
        .andExpect(status().isBadRequest());

    mockMvc
        .perform(
            post("/v1/lists/ranked/movie/entries/" + UUID.randomUUID())
                .header("Authorization", bearer(tokens)))
        .andExpect(status().isNotFound());
  }

  @Test
  void reordersAndRemovesWithCompactPositions() throws Exception {
    TokenResponse tokens = setup();
    UUID userId = userId();
    UUID a = seed(userId, "rank-a", "movie");
    UUID b = seed(userId, "rank-b", "movie");
    UUID c = seed(userId, "rank-c", "movie");
    List<UUID> ids = List.of(a, b, c);
    for (UUID id : ids) {
      add(tokens, "movie", id);
    }

    List<UUID> reversed = new ArrayList<>(ids);
    Collections.reverse(reversed);
    String order =
        "{\"entryIds\":[\""
            + reversed.get(0)
            + "\",\""
            + reversed.get(1)
            + "\",\""
            + reversed.get(2)
            + "\"]}";
    mockMvc
        .perform(
            put("/v1/lists/ranked/movie/order")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content(order))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.entries[0].item.id").value(reversed.get(0).toString()))
        .andExpect(jsonPath("$.entries[2].item.id").value(reversed.get(2).toString()));

    mockMvc
        .perform(
            delete("/v1/lists/ranked/movie/entries/" + reversed.get(1))
                .header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.entries.length()").value(2))
        .andExpect(jsonPath("$.entries[0].position").value(0))
        .andExpect(jsonPath("$.entries[1].position").value(1));

    mockMvc
        .perform(
            put("/v1/lists/ranked/movie/order")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"entryIds\":[\"" + a + "\"]}"))
        .andExpect(status().isBadRequest());
  }

  @Test
  void rejectsAnEleventhEntry() throws Exception {
    TokenResponse tokens = setup();
    UUID userId = userId();
    for (int i = 0; i < 10; i++) {
      add(tokens, "movie", seed(userId, "cap-" + i, "movie"));
    }
    UUID eleventh = seed(userId, "cap-11", "movie");
    mockMvc
        .perform(
            post("/v1/lists/ranked/movie/entries/" + eleventh)
                .header("Authorization", bearer(tokens)))
        .andExpect(status().isConflict());
  }

  @Test
  void concurrentAddsDoNotLoseEntries() throws Exception {
    TokenResponse tokens = setup();
    UUID userId = userId();
    UUID a = seed(userId, "concurrent-a", "movie");
    UUID b = seed(userId, "concurrent-b", "movie");
    CountDownLatch start = new CountDownLatch(1);
    ExecutorService executor = Executors.newFixedThreadPool(2);
    try {
      Future<?> first =
          executor.submit(() -> {
            try {
              start.await();
              rankedLists.add(userId, com.shelfie.catalog.CatalogType.MOVIE, a);
            } catch (InterruptedException exception) {
              Thread.currentThread().interrupt();
            }
          });
      Future<?> second =
          executor.submit(() -> {
            try {
              start.await();
              rankedLists.add(userId, com.shelfie.catalog.CatalogType.MOVIE, b);
            } catch (InterruptedException exception) {
              Thread.currentThread().interrupt();
            }
          });
      start.countDown();
      first.get();
      second.get();
    } finally {
      executor.shutdownNow();
    }

    mockMvc
        .perform(get("/v1/lists/ranked/movie").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.entries.length()").value(2));
  }

  @Test
  void requiresAuthenticationAndCascadesWithTheEntry() throws Exception {
    mockMvc.perform(get("/v1/lists/ranked/movie")).andExpect(status().isUnauthorized());

    TokenResponse tokens = setup();
    UUID userId = userId();
    UUID entry = seed(userId, "cascade-ranked", "movie");
    add(tokens, "movie", entry);
    jdbc.update("DELETE FROM library_entries WHERE id = ?", entry);

    mockMvc
        .perform(get("/v1/lists/ranked/movie").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.entries.length()").value(0));
  }

  @Test
  void databaseConstraintsAndUserCascadeAreEnforced() throws Exception {
    setup();
    UUID userId = userId();
    UUID first = seed(userId, "db-first", "movie");
    UUID second = seed(userId, "db-second", "movie");
    jdbc.update(
        "INSERT INTO ranked_list_entries (user_id, media_type, library_entry_id, position)"
            + " VALUES (?, 'movie', ?, 0)",
        userId,
        first);

    assertThatThrownBy(() ->
            jdbc.update(
                "INSERT INTO ranked_list_entries"
                    + " (user_id, media_type, library_entry_id, position)"
                    + " VALUES (?, 'movie', ?, 1)",
                userId,
                first))
        .isInstanceOf(DataIntegrityViolationException.class);
    assertThatThrownBy(() ->
            jdbc.update(
                "INSERT INTO ranked_list_entries"
                    + " (user_id, media_type, library_entry_id, position)"
                    + " VALUES (?, 'movie', ?, 0)",
                userId,
                second))
        .isInstanceOf(DataIntegrityViolationException.class);
    assertThatThrownBy(() ->
            jdbc.update(
                "INSERT INTO ranked_list_entries"
                    + " (user_id, media_type, library_entry_id, position)"
                    + " VALUES (?, 'movie', ?, 10)",
                userId,
                second))
        .isInstanceOf(DataIntegrityViolationException.class);
    assertThatThrownBy(() ->
            jdbc.update(
                "INSERT INTO ranked_list_entries"
                    + " (user_id, media_type, library_entry_id, position)"
                    + " VALUES (?, 'maybe', ?, 2)",
                userId,
                second))
        .isInstanceOf(DataIntegrityViolationException.class);

    jdbc.update(
        "INSERT INTO ranked_list_entries (user_id, media_type, library_entry_id, position)"
            + " VALUES (?, 'movie', ?, 1)",
        userId,
        second);
    jdbc.update("DELETE FROM users WHERE id = ?", userId);
    assertThat(
            jdbc.queryForObject(
                "SELECT count(*) FROM ranked_list_entries WHERE user_id = ?",
                Integer.class,
                userId))
        .isZero();
  }

  private void add(TokenResponse tokens, String mediaType, UUID entryId) throws Exception {
    mockMvc
        .perform(
            post("/v1/lists/ranked/" + mediaType + "/entries/" + entryId)
                .header("Authorization", bearer(tokens)))
        .andExpect(status().isOk());
  }

  private UUID userId() {
    return jdbc.queryForObject("SELECT id FROM users WHERE username = 'alice'", UUID.class);
  }

  private UUID seed(UUID userId, String externalId, String mediaType) {
    UUID catalogId =
        jdbc.queryForObject(
            """
            INSERT INTO catalog_entries
                (media_type, provider, external_id, title, metadata, fetched_at)
            VALUES (?, 'tmdb', ?, ?, '{}'::jsonb, now())
            RETURNING id
            """,
            (rs, rowNum) -> rs.getObject(1, UUID.class),
            mediaType,
            externalId,
            "Ranked " + externalId);
    return jdbc.queryForObject(
        """
        INSERT INTO library_entries (user_id, catalog_id, status)
        VALUES (?, ?, 'completed')
        RETURNING id
        """,
        (rs, rowNum) -> rs.getObject(1, UUID.class),
        userId,
        catalogId);
  }
}
