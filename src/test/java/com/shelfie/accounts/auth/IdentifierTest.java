package com.shelfie.accounts.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;

@Tag("unit")
class IdentifierTest {

  @Test
  void normalizesAndTrims() {
    assertThat(Identifier.normalize("  Alice@Example.COM ")).isEqualTo("alice@example.com");
    assertThat(Identifier.normalize(null)).isEmpty();
  }

  @Test
  void acceptsValidValues() {
    Identifier.requireValidEmail("alice@example.com");
    Identifier.requireValidUsername("alice_01");
    Identifier.requireValidPassword("password123");
  }

  @Test
  void rejectsInvalidValuesWithAStableCode() {
    assertThatThrownBy(() -> Identifier.requireValidEmail("not-an-email"))
        .isInstanceOfSatisfying(
            AuthException.class,
            exception -> assertThat(exception.code()).isEqualTo("VALIDATION_FAILED"));
    assertThatThrownBy(() -> Identifier.requireValidUsername("Al"))
        .isInstanceOf(AuthException.class);
    assertThatThrownBy(() -> Identifier.requireValidPassword("short"))
        .isInstanceOf(AuthException.class);
  }
}
