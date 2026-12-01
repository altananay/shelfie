@ApplicationModule(
    id = "library",
    displayName = "Library",
    allowedDependencies = {"catalog", "shared"})
package com.shelfie.library;

import org.springframework.modulith.ApplicationModule;
