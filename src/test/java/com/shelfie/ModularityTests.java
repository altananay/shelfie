package com.shelfie;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.List;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.modulith.core.ApplicationModule;
import org.springframework.modulith.core.ApplicationModules;

@Tag("unit")
class ModularityTests {

  private final ApplicationModules modules = ApplicationModules.of(ShelfieApplication.class);

  @Test
  void verifiesModuleBoundaries() {
    modules.verify();
  }

  @Test
  void keepsTheFiveModulesAndShared() {
    assertThat(modules.stream().map(module -> module.getIdentifier().toString()))
        .containsExactlyInAnyOrder("accounts", "catalog", "library", "ratings", "lists", "shared");
  }

  @Test
  void allowsOnlyTheAgreedDependencies() {
    assertThat(allowed("accounts")).containsExactly("shared");
    assertThat(allowed("catalog")).containsExactly("shared");
    assertThat(allowed("library")).containsExactly("catalog", "ratings", "shared");
    assertThat(allowed("ratings")).containsExactly("shared");
    assertThat(allowed("lists")).containsExactly("catalog", "library", "shared");
    assertThat(allowed("shared")).isEmpty();
  }

  private List<String> allowed(String module) {
    ApplicationModule applicationModule = modules.getModuleByName(module).orElseThrow();
    return applicationModule.getAllowedDependencies(modules).stream()
        .map(dependency -> dependency.getTargetModule().getIdentifier().toString())
        .sorted()
        .toList();
  }
}
