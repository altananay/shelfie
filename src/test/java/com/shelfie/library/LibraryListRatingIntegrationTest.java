package com.shelfie.library;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import com.shelfie.accounts.auth.AuthIntegrationTestSupport;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;

@Tag("integration")
class LibraryListRatingIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void sortsRatedEntriesDescendingAndPutsUnratedLast() throws Exception {
    TokenResponse tokens = setup();
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    UUID low = seed(userId, "low", "Low", "2026-01-01T00:00:00Z", 5.0);
    UUID high = seed(userId, "high", "High", "2026-01-02T00:00:00Z", 9.0);
    UUID none = seed(userId, "none", "None", "2026-01-03T00:00:00Z", null);

    mockMvc
        .perform(get("/v1/library?sort=rating").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.items[0].id").value(high.toString()))
        .andExpect(jsonPath("$.items[1].id").value(low.toString()))
        .andExpect(jsonPath("$.items[2].id").value(none.toString()))
        .andExpect(jsonPath("$.items[0].rating").value(9.0));

    mockMvc
        .perform(get("/v1/library?sort=added").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.items[0].id").value(none.toString()));
  }

  @Test
  void breaksRatingTiesByNewestAndPaginates() throws Exception {
    TokenResponse tokens = setup();
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    UUID older = seed(userId, "older-high", "Older high", "2026-01-01T00:00:00Z", 9.0);
    UUID newest = seed(userId, "newer-high", "Newer high", "2026-01-02T00:00:00Z", 9.0);
    seed(userId, "lower", "Lower", "2026-01-03T00:00:00Z", 7.0);

    mockMvc
        .perform(get("/v1/library?sort=rating&limit=1").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.total").value(3))
        .andExpect(jsonPath("$.items[0].id").value(newest.toString()));

    mockMvc
        .perform(
            get("/v1/library?sort=rating&offset=1&limit=1").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.items[0].id").value(older.toString()))
        .andExpect(jsonPath("$.total").value(3));
  }

  @Test
  void ratedFilterReturnsOnlyScoredEntries() throws Exception {
    TokenResponse tokens = setup();
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    UUID high = seed(userId, "rated-high", "High", "2026-01-01T00:00:00Z", 9.0);
    UUID low = seed(userId, "rated-low", "Low", "2026-01-02T00:00:00Z", 7.0);
    seed(userId, "unrated", "Unrated", "2026-01-03T00:00:00Z", null);

    mockMvc
        .perform(get("/v1/library?rated=true&sort=rating").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.total").value(2))
        .andExpect(jsonPath("$.items[0].id").value(high.toString()))
        .andExpect(jsonPath("$.items[1].id").value(low.toString()));

    mockMvc
        .perform(
            get("/v1/library?rated=true&sort=rating&limit=1&offset=1")
                .header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.total").value(2))
        .andExpect(jsonPath("$.items[0].id").value(low.toString()));
  }

  @Test
  void ratingTieUsesIdDescending() throws Exception {
    TokenResponse tokens = setup();
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    UUID first = seed(userId, "tie-a", "Tie A", "2026-01-01T00:00:00Z", 9.0);
    UUID second = seed(userId, "tie-b", "Tie B", "2026-01-01T00:00:00Z", 9.0);
    UUID expected = first.compareTo(second) > 0 ? first : second;

    mockMvc
        .perform(get("/v1/library?rated=true&sort=rating").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.items[0].id").value(expected.toString()));
  }

  @Test
  void ratedFalseReturnsOnlyUnscoredEntries() throws Exception {
    TokenResponse tokens = setup();
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    seed(userId, "rated-false-high", "High", "2026-01-01T00:00:00Z", 9.0);
    UUID unrated = seed(userId, "rated-false-none", "Unrated", "2026-01-02T00:00:00Z", null);
    UUID reviewOnly = seed(userId, "rated-false-review", "Review", "2026-01-03T00:00:00Z", null);
    jdbc.update(
        "INSERT INTO ratings (library_entry_id, review) VALUES (?, 'Sadece yorum')", reviewOnly);

    mockMvc
        .perform(get("/v1/library?rated=false").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.total").value(2))
        .andExpect(jsonPath("$.items[0].id").value(reviewOnly.toString()))
        .andExpect(jsonPath("$.items[1].id").value(unrated.toString()));

    mockMvc
        .perform(get("/v1/library?rated=false&sort=rating").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.total").value(2))
        .andExpect(jsonPath("$.items[0].id").value(reviewOnly.toString()));
  }

  @Test
  void rejectsAnUnknownSortValue() throws Exception {
    TokenResponse tokens = setup();
    mockMvc
        .perform(get("/v1/library?sort=unknown").header("Authorization", bearer(tokens)))
        .andExpect(status().isBadRequest());
  }

  private UUID seed(UUID userId, String externalId, String title, String addedAt, Double score) {
    UUID catalogId =
        jdbc.queryForObject(
            """
            INSERT INTO catalog_entries
                (media_type, provider, external_id, title, metadata, fetched_at)
            VALUES ('movie', 'tmdb', ?, ?, '{}'::jsonb, now())
            RETURNING id
            """,
            (rs, rowNum) -> rs.getObject(1, UUID.class),
            externalId,
            title);
    UUID entryId =
        jdbc.queryForObject(
            """
            INSERT INTO library_entries (user_id, catalog_id, status, added_at)
            VALUES (?, ?, 'completed', ?::timestamptz)
            RETURNING id
            """,
            (rs, rowNum) -> rs.getObject(1, UUID.class),
            userId,
            catalogId,
            addedAt);
    if (score != null) {
      jdbc.update("INSERT INTO ratings (library_entry_id, score) VALUES (?, ?)", entryId, score);
    }
    return entryId;
  }
}
