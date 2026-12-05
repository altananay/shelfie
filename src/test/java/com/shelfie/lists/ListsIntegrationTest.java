package com.shelfie.lists;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import com.shelfie.accounts.auth.AuthIntegrationTestSupport;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;

@Tag("integration")
class ListsIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void returnsRatedAndPlannedCountsByMediaType() throws Exception {
    TokenResponse tokens = setup();
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    seed(userId, "m1", "movie", "planned", null);
    seed(userId, "m2", "movie", "completed", 8.0);
    seed(userId, "m3", "movie", "completed", 7.0);
    seed(userId, "t1", "tv", "planned", null);
    seed(userId, "t2", "tv", "planned", null);
    seed(userId, "b1", "book", "completed", 9.0);
    UUID reviewOnly = seed(userId, "r1", "book", "completed", null);
    jdbc.update(
        "INSERT INTO ratings (library_entry_id, review) VALUES (?, 'Sadece yorum')", reviewOnly);

    mockMvc
        .perform(get("/v1/lists/overview").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.rated.length()").value(4))
        .andExpect(jsonPath("$.rated[0].mediaType").value("movie"))
        .andExpect(jsonPath("$.rated[0].count").value(2))
        .andExpect(jsonPath("$.rated[1].count").value(0))
        .andExpect(jsonPath("$.rated[2].count").value(1))
        .andExpect(jsonPath("$.rated[3].count").value(0))
        .andExpect(jsonPath("$.planned[0].count").value(1))
        .andExpect(jsonPath("$.planned[1].count").value(2))
        .andExpect(jsonPath("$.planned[2].count").value(0))
        .andExpect(jsonPath("$.planned[3].count").value(0));
  }

  @Test
  void requiresAuthentication() throws Exception {
    mockMvc.perform(get("/v1/lists/overview")).andExpect(status().isUnauthorized());
  }

  private UUID seed(UUID userId, String externalId, String mediaType, String status, Double score) {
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
            "List " + externalId);
    UUID entryId =
        jdbc.queryForObject(
            """
            INSERT INTO library_entries (user_id, catalog_id, status)
            VALUES (?, ?, ?)
            RETURNING id
            """,
            (rs, rowNum) -> rs.getObject(1, UUID.class),
            userId,
            catalogId,
            status);
    if (score != null) {
      jdbc.update("INSERT INTO ratings (library_entry_id, score) VALUES (?, ?)", entryId, score);
    }
    return entryId;
  }
}
