package com.shelfie.accounts.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MvcResult;

@Tag("integration")
class AuthLoginIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void logsInWithEmailCaseInsensitively() throws Exception {
    setup("Alice@Example.com", "Alice", "password123");

    TokenResponse tokens = login("ALICE@EXAMPLE.COM", "password123");

    assertThat(tokens.accessToken()).isNotBlank();
    assertThat(tokens.refreshToken()).isNotBlank();
    assertThat(tokens.tokenType()).isEqualTo("Bearer");
    assertThat(tokens.account().email()).isEqualTo("alice@example.com");
  }

  @Test
  void logsInWithUsernameCaseInsensitively() throws Exception {
    setup("alice@example.com", "Alice", "password123");

    TokenResponse tokens = login("ALICE", "password123");

    assertThat(tokens.account().username()).isEqualTo("alice");
  }

  @Test
  void returnsTheSameGenericCodeForWrongPasswordAndUnknownIdentifier() throws Exception {
    setup();

    MvcResult wrongPassword =
        mockMvc
            .perform(
                post("/v1/auth/login")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content("{\"identifier\":\"alice\",\"password\":\"wrong-password\"}"))
            .andExpect(status().isUnauthorized())
            .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"))
            .andReturn();

    MvcResult unknown =
        mockMvc
            .perform(
                post("/v1/auth/login")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content("{\"identifier\":\"nobody\",\"password\":\"password123\"}"))
            .andExpect(status().isUnauthorized())
            .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"))
            .andReturn();

    assertThat(unknown.getResponse().getContentAsString())
        .isEqualTo(wrongPassword.getResponse().getContentAsString());
  }
}
