package com.shelfie.accounts.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import ch.qos.logback.classic.Logger;
import ch.qos.logback.classic.spi.ILoggingEvent;
import ch.qos.logback.core.read.ListAppender;
import java.util.stream.Collectors;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.slf4j.LoggerFactory;
import org.springframework.http.MediaType;

@Tag("integration")
class AuthLoggingIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void neverLogsThePasswordOrTheIdentifier() throws Exception {
    Logger root = (Logger) LoggerFactory.getLogger(Logger.ROOT_LOGGER_NAME);
    ListAppender<ILoggingEvent> appender = new ListAppender<>();
    appender.start();
    root.addAppender(appender);
    AuthDtos.TokenResponse setupTokens;
    AuthDtos.TokenResponse loginTokens;
    try {
      setupTokens = setup();
      loginTokens = login("alice@example.com", "password123");
      mockMvc
          .perform(
              post("/v1/auth/login")
                  .contentType(MediaType.APPLICATION_JSON)
                  .content("{\"identifier\":\"alice\",\"password\":\"wrong-password\"}"))
          .andExpect(status().isUnauthorized());
      mockMvc
          .perform(post("/v1/auth/logout").header("Authorization", bearer(loginTokens)))
          .andExpect(status().isNoContent());
      mockMvc
          .perform(delete("/v1/account").header("Authorization", bearer(setupTokens)))
          .andExpect(status().isNoContent());
    } finally {
      root.detachAppender(appender);
    }

    String logs =
        appender.list.stream()
            .map(ILoggingEvent::getFormattedMessage)
            .collect(Collectors.joining("\n"));

    assertThat(logs)
        .contains("Local account created")
        .contains("Login succeeded")
        .contains("Login failed")
        .contains("Session logged out")
        .contains("Account deleted")
        .doesNotContain("password123")
        .doesNotContain("wrong-password")
        .doesNotContain("alice@example.com")
        .doesNotContain("alice")
        .doesNotContain("Authorization")
        .doesNotContain("Bearer ")
        .doesNotContain(setupTokens.accessToken())
        .doesNotContain(setupTokens.refreshToken())
        .doesNotContain(loginTokens.accessToken())
        .doesNotContain(loginTokens.refreshToken());
  }
}
