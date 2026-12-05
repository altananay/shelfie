package com.shelfie.ratings;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import com.shelfie.accounts.auth.AuthIntegrationTestSupport;
import java.math.BigDecimal;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataIntegrityViolationException;

@Tag("integration")
class RatingIntegrationTest extends AuthIntegrationTestSupport {

  @Autowired RatingService ratings;

  @Test
  void savesUpdatesAndClearsARating() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry();

    ratings.save(entryId, new BigDecimal("8.5"), "  Çok iyi  ");
    Rating saved = ratings.find(entryId).orElseThrow();
    assertThat(saved.score()).isEqualByComparingTo("8.5");
    assertThat(saved.review()).isEqualTo("Çok iyi");

    ratings.save(entryId, new BigDecimal("9.0"), "Daha iyi");
    assertThat(ratings.find(entryId).orElseThrow().score()).isEqualByComparingTo("9.0");
    assertThat(
            jdbc.queryForObject(
                "SELECT count(*) FROM ratings WHERE library_entry_id = ?", Integer.class, entryId))
        .isOne();

    ratings.save(entryId, null, null);
    assertThat(ratings.find(entryId)).isEmpty();
    assertThat(tokens.accessToken()).isNotBlank();
  }

  @Test
  void rejectsInvalidScoresAndTooLongReviews() throws Exception {
    setup();
    seedEntry();
    UUID entryId = firstEntryId();

    assertThatThrownBy(() -> ratings.save(entryId, new BigDecimal("8.3"), null))
        .isInstanceOf(RatingValidationException.class);
    assertThatThrownBy(() -> ratings.save(entryId, new BigDecimal("10.5"), null))
        .isInstanceOf(RatingValidationException.class);
    assertThatThrownBy(() -> ratings.save(entryId, null, "x".repeat(2001)))
        .isInstanceOf(RatingValidationException.class);
  }

  @Test
  void databaseChecksRejectInvalidRatingRows() throws Exception {
    setup();
    UUID entryId = seedEntry();

    assertThatThrownBy(() ->
            jdbc.update("INSERT INTO ratings (library_entry_id, score) VALUES (?, 8.3)", entryId))
        .isInstanceOf(DataIntegrityViolationException.class);
    assertThatThrownBy(() ->
            jdbc.update("INSERT INTO ratings (library_entry_id, score) VALUES (?, 10.5)", entryId))
        .isInstanceOf(DataIntegrityViolationException.class);
    assertThatThrownBy(() ->
            jdbc.update(
                "INSERT INTO ratings (library_entry_id, review) VALUES (?, ?)",
                entryId,
                "x".repeat(2001)))
        .isInstanceOf(DataIntegrityViolationException.class);
    assertThatThrownBy(
            () -> jdbc.update("INSERT INTO ratings (library_entry_id) VALUES (?)", entryId))
        .isInstanceOf(DataIntegrityViolationException.class);

    jdbc.update("INSERT INTO ratings (library_entry_id, score) VALUES (?, 7.0)", entryId);
    assertThatThrownBy(() ->
            jdbc.update("INSERT INTO ratings (library_entry_id, score) VALUES (?, 6.0)", entryId))
        .isInstanceOf(DataIntegrityViolationException.class);
  }

  @Test
  void deletingTheAccountCascadesTheRating() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry();
    ratings.save(entryId, new BigDecimal("7.5"), null);
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));

    jdbc.update("DELETE FROM users WHERE id = ?", userId);

    assertThat(ratings.find(entryId)).isEmpty();
    assertThat(tokens.accessToken()).isNotBlank();
  }

  private UUID seedEntry() {
    UUID catalogId =
        jdbc.queryForObject(
            """
            INSERT INTO catalog_entries
                (media_type, provider, external_id, title, year, metadata, fetched_at)
            VALUES ('movie', 'tmdb', 'rating-test', 'Rating Test', 2024, '{}'::jsonb, now())
            ON CONFLICT (provider, media_type, external_id)
            DO UPDATE SET title = EXCLUDED.title
            RETURNING id
            """,
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));
    return jdbc.queryForObject(
        """
        INSERT INTO library_entries (user_id, catalog_id, status)
        VALUES (?, ?, 'planned')
        ON CONFLICT (user_id, catalog_id) DO UPDATE SET status = EXCLUDED.status
        RETURNING id
        """,
        (rs, rowNum) -> rs.getObject(1, UUID.class),
        userId,
        catalogId);
  }

  private UUID firstEntryId() {
    return jdbc.queryForObject("SELECT id FROM library_entries LIMIT 1", UUID.class);
  }
}
