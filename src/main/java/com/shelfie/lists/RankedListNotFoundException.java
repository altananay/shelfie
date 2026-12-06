package com.shelfie.lists;

public class RankedListNotFoundException extends RuntimeException {

  public RankedListNotFoundException() {
    super("En İyiler kaydı bulunamadı.");
  }
}
