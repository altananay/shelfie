package com.shelfie.accounts.auth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.MediaType;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;

@Tag("integration")
class LogoutIntegrationTest extends AuthIntegrationTestSupport {

  @Autowired JwtEncoder jwtEncoder;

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

  @Test
  void rejectsAnExpiredAccessToken() throws Exception {
    setup();
    Instant now = Instant.now();
    String expired =
        jwtEncoder
            .encode(
                JwtEncoderParameters.from(
                    JwsHeader.with(MacAlgorithm.HS256).build(),
                    JwtClaimsSet.builder()
                        .issuer("shelfie")
                        .subject(UUID.randomUUID().toString())
                        .claim("sid", UUID.randomUUID().toString())
                        .issuedAt(now.minusSeconds(3600))
                        .expiresAt(now.minusSeconds(1800))
                        .build()))
            .getTokenValue();

    mockMvc
        .perform(post("/v1/auth/logout").header("Authorization", "Bearer " + expired))
        .andExpect(status().isUnauthorized());
  }
}
