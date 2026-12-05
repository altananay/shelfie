# ADR 0011 — Artı/eksi maddeleri

- Status: Accepted
- Date: 2026-12-06

## Context
Detay ekranında puan/yorumun yanında kısa artı/eksi maddeleri gösterilecek (07). Maddeler kısa,
bağımsız ve tek tek eklenip silinebilir; detayın mevcut Kaydet'i durum/puan/yorum içindir.

## Decision
- `rating_points` tablosu: `library_entry_id` FK cascade, `kind` (`pro`/`con`), `text` (≤200),
  `created_at`; aynı entry+kind+trim edilmiş metin unique. `ratings` modülü sahiplenir;
  `library` detayı kompoze eder ve entry sahipliğini doğrular.
- Maddeler **anında** eklenir/silinir (`POST/DELETE /v1/library/{id}/points`); detay Kaydet'i
  yalnız durum/puan/yorum içindir. UI helper’ı bunu açıkça söyler.
- Sıra oluşturma sırası; sürükle-sırala yok. Metin düz; duplicate **409**.
- GET detay `points` dizisini kind ve sıra korunarak döner.

## Consequences
- Artı/eksi tek transaction’a bağlı değil; kullanıcı tek tek yönetir.
- Duplicate/limit DB + servis tarafından; ownership her işlemde entry üzerinden.
- Listeler/En İyiler/artı-eksi sıralaması 0007/0008; bu tablo onların dışında.

## Alternatives
- Detay PUT’una gömülü staged maddeler: 07’de Kaydet yok, karmaşık; reddedildi.
- Ayrı serbest notlar: artı/eksi ayrımı ve hızlı tarama kaybolur; reddedildi.
