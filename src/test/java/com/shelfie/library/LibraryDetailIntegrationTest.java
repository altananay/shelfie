package com.shelfie.library;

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
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;

@Tag("integration")
class LibraryDetailIntegrationTest extends AuthIntegrationTestSupport {

  @Autowired LibraryService libraryService;

  @Test
  void loadsAndUpdatesStatusRatingAndReview() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry("detail-test", "Dune", "planned");

    mockMvc
        .perform(get("/v1/library/" + entryId).header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.title").value("Dune"))
        .andExpect(jsonPath("$.rating").doesNotExist())
        .andExpect(jsonPath("$.review").doesNotExist());

    mockMvc
        .perform(
            put("/v1/library/" + entryId)
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"completed\",\"rating\":8.5,\"review\":\"  Çok iyi  \"}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.status").value("completed"))
        .andExpect(jsonPath("$.rating").value(8.5))
        .andExpect(jsonPath("$.review").value("Çok iyi"));

    mockMvc
        .perform(get("/v1/library/" + entryId).header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.rating").value(8.5))
        .andExpect(jsonPath("$.review").value("Çok iyi"));
  }

  @Test
  void addsAndDeletesProsAndConsWithTheDetail() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry("points-detail", "Dune", "planned");

    mockMvc
        .perform(
            post("/v1/library/" + entryId + "/points")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"kind\":\"pro\",\"text\":\"  Güçlü  \"}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.kind").value("pro"))
        .andExpect(jsonPath("$.text").value("Güçlü"));

    String pointId =
        objectMapper
            .readTree(
                mockMvc
                    .perform(
                        post("/v1/library/" + entryId + "/points")
                            .header("Authorization", bearer(tokens))
                            .contentType(MediaType.APPLICATION_JSON)
                            .content("{\"kind\":\"con\",\"text\":\"Kısa\"}"))
                    .andExpect(status().isOk())
                    .andReturn()
                    .getResponse()
                    .getContentAsString())
            .get("id")
            .asText();

    mockMvc
        .perform(get("/v1/library/" + entryId).header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.points.length()").value(2))
        .andExpect(jsonPath("$.points[0].kind").value("pro"));

    mockMvc
        .perform(
            delete("/v1/library/" + entryId + "/points/" + pointId)
                .header("Authorization", bearer(tokens)))
        .andExpect(status().isNoContent());

    mockMvc
        .perform(get("/v1/library/" + entryId).header("Authorization", bearer(tokens)))
        .andExpect(jsonPath("$.points.length()").value(1))
        .andExpect(jsonPath("$.points[0].kind").value("pro"));
  }

  @Test
  void rejectsDuplicateAndInvalidPoints() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry("point-validation", "Dune", "planned");

    mockMvc
        .perform(
            post("/v1/library/" + entryId + "/points")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"kind\":\"pro\",\"text\":\"Aynı\"}"))
        .andExpect(status().isOk());

    mockMvc
        .perform(
            post("/v1/library/" + entryId + "/points")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"kind\":\"pro\",\"text\":\" Aynı \"}"))
        .andExpect(status().isConflict());

    mockMvc
        .perform(
            post("/v1/library/" + entryId + "/points")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"kind\":\"pro\",\"text\":\"   \"}"))
        .andExpect(status().isBadRequest());

    mockMvc
        .perform(
            post("/v1/library/" + entryId + "/points")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"kind\":\"pro\",\"text\":\"" + "x".repeat(201) + "\"}"))
        .andExpect(status().isBadRequest());

    mockMvc
        .perform(
            post("/v1/library/" + entryId + "/points")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"kind\":\"pro\",\"text\":\"  " + "y".repeat(200) + "  \"}"))
        .andExpect(status().isOk());

    mockMvc
        .perform(
            post("/v1/library/" + entryId + "/points")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"kind\":\"pro\",\"text\":\"  " + "z".repeat(201) + "  \"}"))
        .andExpect(status().isBadRequest());

    mockMvc
        .perform(
            post("/v1/library/00000000-0000-0000-0000-000000000001/points")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"kind\":\"pro\",\"text\":\"Yok\"}"))
        .andExpect(status().isNotFound());
  }

  @Test
  void pointOperationsRejectAnotherUserAndAnotherEntry() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry("owner-a", "Dune", "planned");
    UUID otherEntry = seedEntry("owner-b", "Dune Messiah", "planned");
    UUID ownerId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    UUID pointOnOther =
        libraryService
            .addPoint(ownerId, otherEntry, com.shelfie.ratings.RatingPointKind.PRO, "Başka")
            .id();

    assertThatThrownBy(() ->
            libraryService.addPoint(
                UUID.randomUUID(), entryId, com.shelfie.ratings.RatingPointKind.PRO, "Sızma"))
        .isInstanceOf(LibraryNotFoundException.class);
    assertThatThrownBy(() -> libraryService.deletePoint(UUID.randomUUID(), entryId, pointOnOther))
        .isInstanceOf(LibraryNotFoundException.class);
    assertThatThrownBy(() -> libraryService.deletePoint(ownerId, entryId, pointOnOther))
        .isInstanceOf(LibraryNotFoundException.class);
    assertThat(tokens.accessToken()).isNotBlank();
  }

  @Test
  void acceptsRatingOnlyAndReviewOnly() throws Exception {
    TokenResponse tokens = setup();
    UUID ratingOnly = seedEntry("rating-only", "Dune", "planned");
    UUID reviewOnly = seedEntry("review-only", "Dune Messiah", "planned");

    mockMvc
        .perform(
            put("/v1/library/" + ratingOnly)
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"completed\",\"rating\":7.0}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.rating").value(7.0))
        .andExpect(jsonPath("$.review").doesNotExist());

    mockMvc
        .perform(
            put("/v1/library/" + reviewOnly)
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"planned\",\"review\":\"Yorum\"}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.rating").doesNotExist())
        .andExpect(jsonPath("$.review").value("Yorum"));
  }

  @Test
  void rejectsAReviewLongerThanTheLimit() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry("long-review", "Dune", "planned");
    mockMvc
        .perform(
            put("/v1/library/" + entryId)
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"planned\",\"review\":\"" + "x".repeat(2001) + "\"}"))
        .andExpect(status().isBadRequest());
  }

  @Test
  void deletedAccountTokenCannotReadTheDetail() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry("deleted-account", "Dune", "planned");
    mockMvc
        .perform(delete("/v1/account").header("Authorization", bearer(tokens)))
        .andExpect(status().isNoContent());
    mockMvc
        .perform(get("/v1/library/" + entryId).header("Authorization", bearer(tokens)))
        .andExpect(status().isNotFound());
  }

  @Test
  void invalidRatingRollsBackTheStatusChange() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry("rollback-detail", "Dune", "planned");

    mockMvc
        .perform(
            put("/v1/library/" + entryId)
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"completed\",\"rating\":8.3}"))
        .andExpect(status().isBadRequest());

    mockMvc
        .perform(get("/v1/library/" + entryId).header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.status").value("planned"))
        .andExpect(jsonPath("$.rating").doesNotExist());
  }

  @Test
  void clearingRatingAndReviewKeepsTheStatus() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry("clear-detail", "Dune", "completed");
    jdbc.update(
        "INSERT INTO ratings (library_entry_id, score, review) VALUES (?, 7.5, 'ok')", entryId);

    mockMvc
        .perform(
            put("/v1/library/" + entryId)
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"completed\",\"rating\":null,\"review\":null}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.status").value("completed"))
        .andExpect(jsonPath("$.rating").doesNotExist());

    assertThat(
            jdbc.queryForObject(
                "SELECT count(*) FROM ratings WHERE library_entry_id = ?", Integer.class, entryId))
        .isZero();
  }

  @Test
  void requiresAuthenticationAndReturns404ForUnknownEntry() throws Exception {
    mockMvc
        .perform(get("/v1/library/00000000-0000-0000-0000-000000000001"))
        .andExpect(status().isUnauthorized());

    TokenResponse tokens = setup();
    mockMvc
        .perform(
            get("/v1/library/00000000-0000-0000-0000-000000000001")
                .header("Authorization", bearer(tokens)))
        .andExpect(status().isNotFound());
  }

  private UUID seedEntry(String externalId, String title, String status) {
    UUID catalogId =
        jdbc.queryForObject(
            """
            INSERT INTO catalog_entries
                (media_type, provider, external_id, title, year, metadata, fetched_at)
            VALUES ('movie', 'tmdb', ?, ?, 2024, '{}'::jsonb, now())
            RETURNING id
            """,
            (rs, rowNum) -> rs.getObject(1, UUID.class),
            externalId,
            title);
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    return jdbc.queryForObject(
        """
        INSERT INTO library_entries (user_id, catalog_id, status)
        VALUES (?, ?, ?)
        RETURNING id
        """,
        (rs, rowNum) -> rs.getObject(1, UUID.class),
        userId,
        catalogId,
        status);
  }
}
