package com.shelfie.library;

public class LibraryUnauthorizedException extends RuntimeException {

  public LibraryUnauthorizedException() {
    super("Kimlik doğrulama gerekli.");
  }
}
