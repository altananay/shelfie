package com.shelfie.accounts.auth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwsHeader;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;

@Tag("integration")
class AuthProtectedEndpointTest extends AuthIntegrationTestSupport {

  @Autowired JwtEncoder jwtEncoder;

  @Test
  void rejectsARequestWithoutAToken() throws Exception {
    mockMvc
        .perform(account())
        .andExpect(status().isUnauthorized())
        .andExpect(jsonPath("$.code").value("UNAUTHORIZED"));
  }

  @Test
  void returnsTheAccountForAValidToken() throws Exception {
    var tokens = setup();

    mockMvc
        .perform(account().header("Authorization", bearer(tokens)))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.email").value("alice@example.com"))
        .andExpect(jsonPath("$.username").value("alice"));
  }

  @Test
  void rejectsATamperedToken() throws Exception {
    var tokens = setup();

    mockMvc
        .perform(account().header("Authorization", "Bearer " + tokens.accessToken() + "x"))
        .andExpect(status().isUnauthorized());
  }

  @Test
  void rejectsAnExpiredToken() throws Exception {
    var tokens = setup();
    Instant now = Instant.now();
    JwtClaimsSet claims =
        JwtClaimsSet.builder()
            .issuer("shelfie")
            .subject(UUID.randomUUID().toString())
            .claim("sid", UUID.randomUUID().toString())
            .issuedAt(now.minusSeconds(3600))
            .expiresAt(now.minusSeconds(1800))
            .build();
    String expired =
        jwtEncoder
            .encode(JwtEncoderParameters.from(JwsHeader.with(MacAlgorithm.HS256).build(), claims))
            .getTokenValue();

    mockMvc
        .perform(account().header("Authorization", "Bearer " + expired))
        .andExpect(status().isUnauthorized());
  }

  @Test
  void rejectsATokenWithANonUuidSubject() throws Exception {
    Instant now = Instant.now();
    String token =
        jwtEncoder
            .encode(
                JwtEncoderParameters.from(
                    JwsHeader.with(MacAlgorithm.HS256).build(),
                    JwtClaimsSet.builder()
                        .issuer("shelfie")
                        .subject("not-a-uuid")
                        .claim("sid", UUID.randomUUID().toString())
                        .issuedAt(now)
                        .expiresAt(now.plusSeconds(300))
                        .build()))
            .getTokenValue();

    mockMvc
        .perform(account().header("Authorization", "Bearer " + token))
        .andExpect(status().isUnauthorized());
  }

  @Test
  void rejectsATokenWithANonUuidSessionId() throws Exception {
    Instant now = Instant.now();
    String token =
        jwtEncoder
            .encode(
                JwtEncoderParameters.from(
                    JwsHeader.with(MacAlgorithm.HS256).build(),
                    JwtClaimsSet.builder()
                        .issuer("shelfie")
                        .subject(UUID.randomUUID().toString())
                        .claim("sid", "not-a-uuid")
                        .issuedAt(now)
                        .expiresAt(now.plusSeconds(300))
                        .build()))
            .getTokenValue();

    mockMvc
        .perform(post("/v1/auth/logout").header("Authorization", "Bearer " + token))
        .andExpect(status().isUnauthorized());
  }

  @Test
  void rejectsATokenWithoutASessionId() throws Exception {
    Instant now = Instant.now();
    String token =
        jwtEncoder
            .encode(
                JwtEncoderParameters.from(
                    JwsHeader.with(MacAlgorithm.HS256).build(),
                    JwtClaimsSet.builder()
                        .issuer("shelfie")
                        .subject(UUID.randomUUID().toString())
                        .issuedAt(now)
                        .expiresAt(now.plusSeconds(300))
                        .build()))
            .getTokenValue();

    mockMvc
        .perform(post("/v1/auth/logout").header("Authorization", "Bearer " + token))
        .andExpect(status().isUnauthorized());
  }

  @Test
  void keepsPublicEndpointsOpen() throws Exception {
    mockMvc.perform(get("/v1/health")).andExpect(status().isOk());
    mockMvc
        .perform(get("/v1/auth/status"))
        .andExpect(status().isOk())
        .andExpect(jsonPath("$.accountExists").value(false));
  }
}
