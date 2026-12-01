package com.shelfie.accounts.auth;

import static org.assertj.core.api.Assertions.assertThat;

import ch.qos.logback.classic.Logger;
import ch.qos.logback.classic.spi.ILoggingEvent;
import ch.qos.logback.core.read.ListAppender;
import java.util.stream.Collectors;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.slf4j.LoggerFactory;

@Tag("integration")
class AuthLoggingIntegrationTest extends AuthIntegrationTestSupport {

  @Test
  void neverLogsThePasswordOrTheIdentifier() throws Exception {
    Logger root = (Logger) LoggerFactory.getLogger(Logger.ROOT_LOGGER_NAME);
    ListAppender<ILoggingEvent> appender = new ListAppender<>();
    appender.start();
    root.addAppender(appender);
    try {
      setup();
      login("alice@example.com", "password123");
    } finally {
      root.detachAppender(appender);
    }

    String logs =
        appender.list.stream()
            .map(ILoggingEvent::getFormattedMessage)
            .collect(Collectors.joining("\n"));

    assertThat(logs).doesNotContain("password123").doesNotContain("alice@example.com");
  }
}
