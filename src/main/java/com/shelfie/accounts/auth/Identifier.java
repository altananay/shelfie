package com.shelfie.accounts.auth;

import java.util.Locale;
import java.util.regex.Pattern;

public final class Identifier {

  private static final Pattern EMAIL = Pattern.compile("^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$");
  private static final Pattern USERNAME = Pattern.compile("^[a-z0-9_]{3,30}$");

  private Identifier() {}

  public static String normalize(String value) {
    return value == null ? "" : value.trim().toLowerCase(Locale.ROOT);
  }

  public static void requireValidEmail(String email) {
    if (!EMAIL.matcher(email).matches()) {
      throw AuthException.badRequest("VALIDATION_FAILED", "Geçerli bir e-posta adresi girin.");
    }
  }

  public static void requireValidUsername(String username) {
    if (!USERNAME.matcher(username).matches()) {
      throw AuthException.badRequest(
          "VALIDATION_FAILED", "Kullanıcı adı 3-30 karakter olmalı; harf, rakam ve _ kullanın.");
    }
  }

  public static void requireValidPassword(String password) {
    if (password == null || password.length() < 8 || password.length() > 128) {
      throw AuthException.badRequest("VALIDATION_FAILED", "Parola 8-128 karakter arasında olmalı.");
    }
  }
}
