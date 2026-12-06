package com.shelfie.accounts.auth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.MvcResult;
import org.testcontainers.postgresql.PostgreSQLContainer;
import tools.jackson.databind.ObjectMapper;

@SpringBootTest
@AutoConfigureMockMvc
public abstract class AuthIntegrationTestSupport {

  // Deliberately not @Container: the database must stay up across the auth test classes.
  static final PostgreSQLContainer POSTGRES = new PostgreSQLContainer("postgres:18-alpine");

  static {
    POSTGRES.start();
  }

  @DynamicPropertySource
  protected static void datasource(DynamicPropertyRegistry registry) {
    registry.add("spring.datasource.url", POSTGRES::getJdbcUrl);
    registry.add("spring.datasource.username", POSTGRES::getUsername);
    registry.add("spring.datasource.password", POSTGRES::getPassword);
  }

  @Autowired protected MockMvc mockMvc;
  @Autowired protected ObjectMapper objectMapper;
  @Autowired protected JdbcTemplate jdbc;
  @Autowired protected LoginRateLimiter rateLimiter;

  @BeforeEach
  protected void cleanDatabaseAndLimiter() {
    jdbc.update("DELETE FROM ranked_list_entries");
    jdbc.update("DELETE FROM rating_points");
    jdbc.update("DELETE FROM ratings");
    jdbc.update("DELETE FROM library_entries");
    jdbc.update("DELETE FROM catalog_entries");
    jdbc.update("DELETE FROM parameters");
    jdbc.update("DELETE FROM sessions");
    jdbc.update("DELETE FROM users");
    rateLimiter.reset();
  }

  protected TokenResponse setup(String email, String username, String password) throws Exception {
    MvcResult result =
        mockMvc
            .perform(
                post("/v1/auth/setup")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(
                        "{\"email\":\""
                            + email
                            + "\",\"username\":\""
                            + username
                            + "\",\"password\":\""
                            + password
                            + "\"}"))
            .andExpect(status().isCreated())
            .andReturn();
    return objectMapper.readValue(result.getResponse().getContentAsString(), TokenResponse.class);
  }

  protected TokenResponse setup() throws Exception {
    return setup("alice@example.com", "alice", "password123");
  }

  protected TokenResponse login(String identifier, String password) throws Exception {
    MvcResult result =
        mockMvc
            .perform(
                post("/v1/auth/login")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content(
                        "{\"identifier\":\""
                            + identifier
                            + "\",\"password\":\""
                            + password
                            + "\"}"))
            .andExpect(status().isOk())
            .andReturn();
    return objectMapper.readValue(result.getResponse().getContentAsString(), TokenResponse.class);
  }

  protected TokenResponse refresh(String rawRefresh) throws Exception {
    MvcResult result =
        mockMvc
            .perform(
                post("/v1/auth/refresh")
                    .contentType(MediaType.APPLICATION_JSON)
                    .content("{\"refreshToken\":\"" + rawRefresh + "\"}"))
            .andExpect(status().isOk())
            .andReturn();
    return objectMapper.readValue(result.getResponse().getContentAsString(), TokenResponse.class);
  }

  protected String bearer(TokenResponse tokens) {
    return "Bearer " + tokens.accessToken();
  }

  protected org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder account() {
    return get("/v1/account");
  }
}
