package com.shelfie.ratings;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import com.shelfie.accounts.auth.AuthDtos.TokenResponse;
import com.shelfie.accounts.auth.AuthIntegrationTestSupport;
import java.util.UUID;
import org.junit.jupiter.api.Tag;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.dao.DataIntegrityViolationException;

@Tag("integration")
class RatingPointIntegrationTest extends AuthIntegrationTestSupport {

  @Autowired RatingPointService points;

  @Test
  void addsTrimsListsAndDeletesPoints() throws Exception {
    TokenResponse tokens = setup();
    UUID entryId = seedEntry();

    RatingPoint pro = points.add(entryId, RatingPointKind.PRO, "  Güçlü oyun  ");
    RatingPoint con = points.add(entryId, RatingPointKind.CON, "Kısa");

    assertThat(pro.text()).isEqualTo("Güçlü oyun");
    assertThat(points.findByEntryId(entryId))
        .extracting(RatingPoint::id)
        .containsExactly(pro.id(), con.id());

    assertThat(points.delete(entryId, pro.id())).isTrue();
    assertThat(points.findByEntryId(entryId)).extracting(RatingPoint::id).containsExactly(con.id());
    assertThat(tokens.accessToken()).isNotBlank();
  }

  @Test
  void rejectsEmptyLongAndDuplicatePoints() throws Exception {
    setup();
    UUID entryId = seedEntry();

    assertThatThrownBy(() -> points.add(entryId, RatingPointKind.PRO, "   "))
        .isInstanceOf(RatingPointValidationException.class);
    assertThatThrownBy(() -> points.add(entryId, RatingPointKind.PRO, "x".repeat(201)))
        .isInstanceOf(RatingPointValidationException.class);

    points.add(entryId, RatingPointKind.PRO, "Aynı");
    assertThatThrownBy(() -> points.add(entryId, RatingPointKind.PRO, " Aynı "))
        .isInstanceOf(RatingPointConflictException.class);
    assertThat(points.findByEntryId(entryId)).hasSize(1);

    RatingPoint padded = points.add(entryId, RatingPointKind.CON, "  " + "x".repeat(200) + "  ");
    assertThat(padded.text()).hasSize(200);
  }

  @Test
  void databaseChecksAndUniquenessAreEnforced() throws Exception {
    setup();
    UUID entryId = seedEntry();

    assertThatThrownBy(() ->
            jdbc.update(
                "INSERT INTO rating_points (library_entry_id, kind, text)"
                    + " VALUES (?, 'maybe', 'x')",
                entryId))
        .isInstanceOf(DataIntegrityViolationException.class);
    assertThatThrownBy(() ->
            jdbc.update(
                "INSERT INTO rating_points (library_entry_id, kind, text)"
                    + " VALUES (?, 'pro', '   ')",
                entryId))
        .isInstanceOf(DataIntegrityViolationException.class);
    assertThatThrownBy(() ->
            jdbc.update(
                "INSERT INTO rating_points (library_entry_id, kind, text)"
                    + " VALUES (?, 'pro', ?)",
                entryId,
                "x".repeat(201)))
        .isInstanceOf(DataIntegrityViolationException.class);

    points.add(entryId, RatingPointKind.PRO, "Tek");
    assertThatThrownBy(() -> points.add(entryId, RatingPointKind.PRO, "Tek"))
        .isInstanceOf(RatingPointConflictException.class);
  }

  @Test
  void deletingTheAccountCascadesPoints() throws Exception {
    setup();
    UUID entryId = seedEntry();
    points.add(entryId, RatingPointKind.PRO, "Kalıcı");
    UUID userId =
        jdbc.queryForObject(
            "SELECT id FROM users WHERE username = 'alice'",
            (rs, rowNum) -> rs.getObject(1, UUID.class));

    jdbc.update("DELETE FROM users WHERE id = ?", userId);

    assertThat(
            jdbc.queryForObject(
                "SELECT count(*) FROM rating_points WHERE library_entry_id = ?",
                Integer.class,
                entryId))
        .isZero();
  }

  @Test
  void directDatabaseUniqueAndNormalizationAreEnforced() throws Exception {
    setup();
    UUID entryId = seedEntry();
    jdbc.update(
        "INSERT INTO rating_points (library_entry_id, kind, text)" + " VALUES (?, 'pro', 'DB tek')",
        entryId);

    assertThatThrownBy(() ->
            jdbc.update(
                "INSERT INTO rating_points (library_entry_id, kind, text)"
                    + " VALUES (?, 'pro', 'DB tek')",
                entryId))
        .isInstanceOf(DataIntegrityViolationException.class);
    assertThatThrownBy(() ->
            jdbc.update(
                "INSERT INTO rating_points (library_entry_id, kind, text)"
                    + " VALUES (?, 'con', ' Ham ')",
                entryId))
        .isInstanceOf(DataIntegrityViolationException.class);
  }

  @Test
  void deletingTheLibraryEntryCascadesPoints() throws Exception {
    setup();
    UUID entryId = seedEntry();
    points.add(entryId, RatingPointKind.CON, "Silinir");

    jdbc.update("DELETE FROM library_entries WHERE id = ?", entryId);

    assertThat(
            jdbc.queryForObject(
                "SELECT count(*) FROM rating_points WHERE library_entry_id = ?",
                Integer.class,
                entryId))
        .isZero();
  }

  private UUID seedEntry() {
    UUID catalogId =
        jdbc.queryForObject(
            """
            INSERT INTO catalog_entries
                (media_type, provider, external_id, title, year, metadata, fetched_at)
            VALUES ('movie', 'tmdb', 'point-test', 'Point Test', 2024, '{}'::jsonb, now())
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
}
