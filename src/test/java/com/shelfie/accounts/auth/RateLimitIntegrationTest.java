package com.shelfie.accounts.auth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

@Tag("integration")
class RateLimitIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void blocksAfterFiveFailedLoginsAndResetsOnSuccess() throws Exception {
    setup();

    for (int attempt = 0; attempt < 5; attempt++) {
      mockMvc
          .perform(
              post("/v1/auth/login")
                  .contentType(MediaType.APPLICATION_JSON)
                  .content("{\"identifier\":\"alice\",\"password\":\"wrong-password\"}"))
          .andExpect(status().isUnauthorized());
    }

    mockMvc
        .perform(
            post("/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"identifier\":\"alice\",\"password\":\"wrong-password\"}"))
        .andExpect(status().isTooManyRequests())
        .andExpect(header().exists("Retry-After"))
        .andExpect(jsonPath("$.code").value("RATE_LIMITED"));

    // Even the right password is refused while the window is open.
    mockMvc
        .perform(
            post("/v1/auth/login")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"identifier\":\"alice\",\"password\":\"password123\"}"))
        .andExpect(status().isTooManyRequests());

    rateLimiter.reset();
    login("alice", "password123");
  }
}
