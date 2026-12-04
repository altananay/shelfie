package com.shelfie.library;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import com.shelfie.accounts.auth.AuthIntegrationTestSupport;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;
import tools.jackson.databind.JsonNode;

@Tag("integration")
class LibraryIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void addsALibraryEntryAndListsIt() throws Exception {
    TokenResponse tokens = setup();
    UUID catalogId = seedMovie();

    MvcResult result =
        mockMvc
            .perform(
                post("/v1/library")
                    .header("Authorization", bearer(tokens))
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(
                        "{\"provider\":\"tmdb\",\"mediaType\":\"movie\",\"externalId\":\"603\"}"))
            .andExpect(status().isCreated())
            .andExpect(jsonPath("$.title").value("The Matrix"))
            .andExpect(jsonPath("$.status").value("planned"))
            .andReturn();

    JsonNode body = objectMapper.readTree(result.getResponse().getContentAsString());
    String entryId = body.get("id").asText();

    mockMvc
        .perform(get("/v1/library").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.total").value(1))
        .andExpect(jsonPath("$.items[0].title").value("The Matrix"));

    mockMvc
        .perform(
            patch("/v1/library/" + entryId)
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"completed\"}"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.status").value("completed"));

    mockMvc
        .perform(
            get("/v1/library?type=movie&status=completed").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.total").value(1));

    assertThat(catalogId).isNotNull();
  }

  @Test
  void addsWithAnExplicitStatus() throws Exception {
    TokenResponse tokens = setup();
    seedMovie();

    mockMvc
        .perform(
            post("/v1/library")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    "{\"provider\":\"tmdb\",\"mediaType\":\"movie\",\"externalId\":\"603\",\"status\":\"completed\"}"))
        .andExpect(status().isCreated())
        .andExpect(jsonPath("$.status").value("completed"));
  }

  @Test
  void rejectsADuplicateLibraryEntry() throws Exception {
    TokenResponse tokens = setup();
    seedMovie();

    String payload = "{\"provider\":\"tmdb\",\"mediaType\":\"movie\",\"externalId\":\"603\"}";
    mockMvc
        .perform(
            post("/v1/library")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content(payload))
        .andExpect(status().isCreated());

    mockMvc
        .perform(
            post("/v1/library")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content(payload))
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("LIBRARY_ENTRY_EXISTS"));
  }

  @Test
  void filtersToAnEmptyLibraryAndRejectsInvalidPagination() throws Exception {
    TokenResponse tokens = setup();
    seedMovie();

    mockMvc
        .perform(get("/v1/library?type=game").header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.total").value(0))
        .andExpect(jsonPath("$.items").isEmpty());

    mockMvc
        .perform(get("/v1/library?limit=0").header("Authorization", bearer(tokens)))
        .andExpect(status().isBadRequest());
  }

  @Test
  void rejectsAnInvalidStatus() throws Exception {
    TokenResponse tokens = setup();
    seedMovie();
    MvcResult result =
        mockMvc
            .perform(
                post("/v1/library")
                    .header("Authorization", bearer(tokens))
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(
                        "{\"provider\":\"tmdb\",\"mediaType\":\"movie\",\"externalId\":\"603\"}"))
            .andExpect(status().isCreated())
            .andReturn();
    String entryId =
        objectMapper.readTree(result.getResponse().getContentAsString()).get("id").asText();

    mockMvc
        .perform(
            patch("/v1/library/" + entryId)
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"bogus\"}"))
        .andExpect(status().isBadRequest());
  }

  @Test
  void requiresAuthentication() throws Exception {
    mockMvc.perform(get("/v1/library")).andExpect(status().isUnauthorized());
    mockMvc
        .perform(
            post("/v1/library")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"provider\":\"tmdb\",\"mediaType\":\"movie\",\"externalId\":\"603\"}"))
        .andExpect(status().isUnauthorized());
    mockMvc
        .perform(
            patch("/v1/library/00000000-0000-0000-0000-000000000603")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"status\":\"completed\"}"))
        .andExpect(status().isUnauthorized());
  }

  @Test
  void searchRequiresAQuery() throws Exception {
    TokenResponse tokens = setup();
    mockMvc
        .perform(get("/v1/search").header("Authorization", bearer(tokens)))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
  }

  @Test
  void accountDeletionCascadesLibraryEntries() throws Exception {
    TokenResponse tokens = setup();
    seedMovie();

    mockMvc
        .perform(
            post("/v1/library")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"provider\":\"tmdb\",\"mediaType\":\"movie\",\"externalId\":\"603\"}"))
        .andExpect(status().isCreated());

    mockMvc
        .perform(delete("/v1/account").header("Authorization", bearer(tokens)))
        .andExpect(status().isNoContent());

    assertThat(jdbc.queryForObject("SELECT count(*) FROM library_entries", Integer.class)).isZero();
    assertThat(jdbc.queryForObject("SELECT count(*) FROM catalog_entries", Integer.class)).isOne();

    mockMvc
        .perform(
            post("/v1/library")
                .header("Authorization", bearer(tokens))
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"provider\":\"tmdb\",\"mediaType\":\"movie\",\"externalId\":\"603\"}"))
        .andExpect(status().isUnauthorized());
  }

  private UUID seedMovie() {
    return jdbc.queryForObject(
        """
        INSERT INTO catalog_entries
            (media_type, provider, external_id, title, year, creator, cover_url, metadata, fetched_at)
        VALUES ('movie', 'tmdb', '603', 'The Matrix', 1999, 'Wachowski', NULL,
                '{}'::jsonb, now())
        RETURNING id
        """,
        (rs, rowNum) -> rs.getObject(1, UUID.class));
  }
}
