package com.shelfie.accounts.auth;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

@Tag("integration")
class RequestSizeLimitIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void rejectsBodiesOver32Kb() throws Exception {
    String huge = "x".repeat(33 * 1024);
    mockMvc
        .perform(
            post("/v1/auth/setup")
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    "{\"email\":\"alice@example.com\",\"username\":\"alice\",\"password\":\""
                        + huge
                        + "\"}"))
        .andExpect(status().isPayloadTooLarge())
        .andExpect(jsonPath("$.code").value("PAYLOAD_TOO_LARGE"));
  }

  @Test
  void rejectsABodyWithoutAContentTypeBeforeParsing() throws Exception {
    mockMvc
        .perform(
            post("/v1/auth/setup")
                .content(
                    "{\"email\":\"alice@example.com\",\"username\":\"alice\",\"password\":\"password123\"}"))
        .andExpect(status().isUnsupportedMediaType());
  }

  @Test
  void rejectsChunkedBodiesWithoutATrustworthyLength() throws Exception {
    mockMvc
        .perform(
            post("/v1/auth/setup")
                .header("Transfer-Encoding", "chunked")
                .contentType(MediaType.APPLICATION_JSON)
                .content(
                    "{\"email\":\"alice@example.com\",\"username\":\"alice\",\"password\":\"password123\"}"))
        .andExpect(status().isPayloadTooLarge())
        .andExpect(jsonPath("$.code").value("PAYLOAD_TOO_LARGE"));
  }
}
