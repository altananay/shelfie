package com.shelfie.accounts.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

@Tag("integration")
class AccountDeletionIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void deletesTheAccountAndEverySession() throws Exception {
    TokenResponse tokens = setup();

    mockMvc
        .perform(delete("/v1/account").header("Authorization", bearer(tokens)))
        .andExpect(status().isNoContent());

    assertThat(jdbc.queryForObject("SELECT count(*) FROM users", Integer.class)).isZero();
    assertThat(jdbc.queryForObject("SELECT count(*) FROM sessions", Integer.class)).isZero();

    mockMvc
        .perform(account().header("Authorization", bearer(tokens)))
        .andExpect(status().isUnauthorized());

    mockMvc
        .perform(
            post("/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"identifier\":\"alice\",\"password\":\"password123\"}"))
        .andExpect(status().isUnauthorized())
        .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));
  }
}
