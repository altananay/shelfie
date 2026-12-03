package com.shelfie.accounts.auth;

import java.time.Instant;
import java.util.UUID;

public record SessionRow(
    UUID id,
    UUID userId,
    UUID familyId,
    String refreshHash,
    Instant expiresAt,
    Instant rotatedAt,
    Instant revokedAt) {}
