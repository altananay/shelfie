package com.shelfie.accounts.auth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

@Tag("integration")
class LogoutIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void logoutRevokesOnlyThatDeviceSession() throws Exception {
    setup();
    TokenResponse deviceA = login("alice", "password123");
    TokenResponse deviceB = login("alice", "password123");

    mockMvc
        .perform(post("/v1/auth/logout").header("Authorization", bearer(deviceA)))
        .andExpect(status().isNoContent());

    mockMvc
        .perform(
            post("/v1/auth/refresh")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"refreshToken\":\"" + deviceA.refreshToken() + "\"}"))
        .andExpect(status().isUnauthorized());

    // The other device keeps its own session family.
    refresh(deviceB.refreshToken());
  }

  @Test
  void logoutRequiresAToken() throws Exception {
    mockMvc.perform(post("/v1/auth/logout")).andExpect(status().isUnauthorized());
  }
}
