@ApplicationModule(
    id = "library",
    displayName = "Library",
    allowedDependencies = {"catalog", "ratings", "shared"})
package com.shelfie.library;

import org.springframework.modulith.ApplicationModule;
