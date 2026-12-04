package com.shelfie.library;

public class LibraryNotFoundException extends RuntimeException {

  public LibraryNotFoundException() {
    super("Kütüphane kaydı bulunamadı.");
  }
}
