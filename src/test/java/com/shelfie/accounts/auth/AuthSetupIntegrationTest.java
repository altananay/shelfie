package com.shelfie.accounts.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

@Tag("integration")
class AuthSetupIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void reportsThatNoAccountExistsYet() throws Exception {
    mockMvc
        .perform(get("/v1/auth/status"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.accountExists").value(false));
  }

  @Test
  void setupCreatesTheAccountAndHashesThePassword() throws Exception {
    setup("Alice@Example.com", "Alice", "password123");

    mockMvc
        .perform(get("/v1/auth/status"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.accountExists").value(true));

    String hash = jdbc.queryForObject("SELECT password_hash FROM users", String.class);
    assertThat(hash).startsWith("$argon2id$").isNotEqualTo("password123");
    assertThat(jdbc.queryForObject("SELECT email FROM users", String.class))
        .isEqualTo("alice@example.com");
    assertThat(jdbc.queryForObject("SELECT username FROM users", String.class)).isEqualTo("alice");
  }

  @Test
  void rejectsASecondSetup() throws Exception {
    setup();

    mockMvc
        .perform(
            post("/v1/auth/setup")
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    "{\"email\":\"bob@example.com\",\"username\":\"bob\",\"password\":\"password456\"}"))
        .andExpect(status().isConflict())
        .andExpect(jsonPath("$.code").value("ACCOUNT_EXISTS"));
  }

  @Test
  void rejectsAnInvalidEmail() throws Exception {
    mockMvc
        .perform(
            post("/v1/auth/setup")
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    "{\"email\":\"not-an-email\",\"username\":\"alice\",\"password\":\"password123\"}"))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("VALIDATION_FAILED"));
  }

  @Test
  void rejectsAnInvalidUsername() throws Exception {
    mockMvc
        .perform(
            post("/v1/auth/setup")
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    "{\"email\":\"alice@example.com\",\"username\":\"Al\",\"password\":\"password123\"}"))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("VALIDATION_FAILED"));
  }

  @Test
  void rejectsAShortPassword() throws Exception {
    mockMvc
        .perform(
            post("/v1/auth/setup")
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    "{\"email\":\"alice@example.com\",\"username\":\"alice\",\"password\":\"short\"}"))
        .andExpect(status().isBadRequest())
        .andExpect(jsonPath("$.code").value("VALIDATION_FAILED"));
  }
}
