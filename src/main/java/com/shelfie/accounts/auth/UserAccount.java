package com.shelfie.accounts.auth;

import java.time.Instant;
import java.util.UUID;

public record UserAccount(
    UUID id, String email, String username, String passwordHash, Instant createdAt) {}
