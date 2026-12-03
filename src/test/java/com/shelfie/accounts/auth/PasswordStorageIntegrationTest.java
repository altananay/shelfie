package com.shelfie.accounts.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

@Tag("integration")
class PasswordStorageIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void storesAnArgon2HashAndNeverReturnsThePassword() throws Exception {
    MvcResult result =
        mockMvc
            .perform(
                post("/v1/auth/setup")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(
                        "{\"email\":\"alice@example.com\",\"username\":\"alice\",\"password\":\"password123\"}"))
            .andExpect(status().isCreated())
            .andReturn();

    assertThat(result.getResponse().getContentAsString()).doesNotContain("password123");

    String hash = jdbc.queryForObject("SELECT password_hash FROM users", String.class);
    assertThat(hash).startsWith("$argon2id$").isNotEqualTo("password123");
  }
}
