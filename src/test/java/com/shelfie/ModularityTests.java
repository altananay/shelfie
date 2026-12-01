package com.shelfie;

import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.modulith.core.ApplicationModules;

@Tag("unit")
class ModularityTests {

  @Test
  void verifiesModuleBoundaries() {
    ApplicationModules.of(ShelfieApplication.class).verify();
  }
}
