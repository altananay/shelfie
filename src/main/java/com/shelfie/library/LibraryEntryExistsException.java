package com.shelfie.library;

public class LibraryEntryExistsException extends RuntimeException {

  public LibraryEntryExistsException() {
    super("Bu kayıt zaten kütüphanede.");
  }
}
