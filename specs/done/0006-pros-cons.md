# Spec 0006 — Detayda artı/eksiler

- Status: Shipped
- Owner: altananay
- Created: 2026-12-05
- Design: `docs/design/ios/07-detay-arti-eksi.png` (artı/eksi); mevcut 03 detayı
- Builds on: 0005 kütüphane detayı/puan/yorum

## Why
Kullanıcı bir eseri puanla/yorumla anlatıyor; ancak kısa **artı** ve **eksi** maddeleriyle
güçlü/zayıf yanlarını hızlıca işaretleyemiyor. 07 tasarımı detay ekranının bu ihtiyacını gösteriyor.

## Scope
- 0005 detay ekranına **ARTILAR** ve **EKSİLER** bölümleri; her madde kısa düz metin.
- Madde ekleme (inline alan + Ekle), silme (×), anında kaydetme.
- `GET /v1/library/{id}` yanıtı maddeleri döner; detay Kaydet akışı (durum/puan/yorum) bozulmaz.
- Yeni V6 tablosu ve `ratings` modülü içinde servis; iOS detay UI/testleri.
- **Kapsam dışı:** listeler/En İyiler (0007/0008), özel listeler, maddeleri sıralama/richtext,
  beğeni, başka kullanıcı, web.

## Requirements
- **R1 — Detay:** `GET /v1/library/{id}` `points` dizisi döner; her point `id`, `kind` (`pro`/`con`),
  `text`, `createdAt`; artılar/eksiler ayrı gösterilir, oluşturma sırası korunur.
- **R2 — Ekle:** `POST /v1/library/{id}/points` `{kind, text}`; metin trim edilir, boş olamaz,
  **≤200 karakter**; aynı entry için aynı kind+metin tekrarı 409/400 (net mesaj); başarılı yanıt
  point. Artı/eksi **anında** kaydedilir; 0005 Kaydet’i beklemez.
- **R3 — Sil:** `DELETE /v1/library/{id}/points/{pointId}`; sahiplik; yoksa 404; 204.
- **R4 — Sahiplik/auth:** Tüm uçlar auth ister; entry kullanıcıya ait değilse 404; başka entry’nin
  point’i silinemez. Kullanıcı/entry silme cascade.
- **R5 — V6:** `rating_points` id, library_entry_id FK cascade, kind CHECK, text CHECK (boş değil,
  ≤200), created_at; entry+kind+text unique. `ratings` modülü sahiplenir; `library` kompoze eder.
- **R6 — Mevcut detay:** durum/puan/yorum Kaydet atomik davranışı, 0,5 puan, clear, sort ve
  list rating alanı değişmez.
- **R7 — UI:** 03 detayına 07 uyumlu bölümler; inline “Artı ekle/Eksi ekle”, Ekle, satırda ×;
  boş/loading/hata; “anında kaydedilir” ipucu; klavye “Bitti”; VoiceOver etiketleri ve Dynamic Type;
  kaynak etiketi yok.
- **R8 — Test:** V6/CHECK/unique/cascade; servis/controller auth+ownership+trim+limit+duplicate;
  iOS client/VM add/delete; simülatör 07 akışı; `scripts/check`.
- **R9 — Hata:** 400 doğrulama, 404 sahiplik/yok, 401 auth; kısmi yazım yok; Türkçe mesaj.

## Acceptance criteria (8–10)
- [x] AC-1 — Detay GET point’leri kind/sıra ile döner; UI iki bölümde gösterir.
- [x] AC-2 — Artı/eksi ekleme trim/≤200/boş/kind doğrulamasıyla anında çalışır; duplicate engellenir.
- [x] AC-3 — × silme 204; başka kullanıcı/entry point’i 404; UI’dan kaldırılır.
- [x] AC-4 — V6 tablo/CHECK/unique/cascade; migration testi.
- [x] AC-5 — Auth/ownership; 400/401/404/409 ve Türkçe. Gerçek ikinci hesap testi yok (tek hesap Info).
- [x] AC-6 — 0005 durum/puan/yorum Kaydet, clear ve sort regresyonsuz.
- [x] AC-7 — 07 UI: iki bölüm, inline ekleme, ×, boş/loading/error, klavye “Bitti”, kaynak etiketi yok.
- [x] AC-8 — iOS client/VM testleri; simülatörde ekle→görün→sil→kalıcı; telefon manuel.
- [x] AC-9 — VoiceOver/AX5/Dynamic Type kod düzeyinde; telefon turu **B-11**’de.
- [x] AC-10 — `scripts/check` yeşil; review/QA; docs/ADR; 0007/0008 kapsamı ayrı.

## Decisions / assumptions
- **D1 Anında CRUD:** 07’de Kaydet yok; maddeler ekle/sil ile anında kalıcı. Detayın mevcut Kaydet’i
  yalnız durum/puan/yorum içindir; UI’da “Artı/eksiler anında kaydedilir.” yazar.
- **D2 Modül:** `ratings` puan/yorumla aynı aggregate’e yakın; tabloyu/servisi o sahiplenir.
  `library` detay kompozisyonu ve entry ownership için `ratings`e bağımlı kalır.
- **D3 Sıra:** Maddeler oluşturma sırası; sürükle-sırala yok (0007/0008).
- **D4 Metin:** düz metin ≤200; duplicate aynı kind+metin (trim case-sensitive).
- **D5 Silme:** onay yok; tek ×; 404 idempotent değil.
- **D6 Rate limit:** yok v1; kullanıcı kendi verisi.

## Out of scope
- Listeler/En İyiler/özel listeler, sıralama, puan/yorum UI değişikliği, rich text, tepki/beğeni,
  başka kullanıcı yorumları, web.

## Risks
- **Detay Kaydet karışıklığı** → helper metin + maddelerin anında kalıcı olduğunu test/kanıt.
- **Ownership** → her point işlemi önce entry sahipliği.
- **Duplicate** → DB unique + servis mesajı.
- **Uzun metin** → 200 limiti backend+UI.
- **Klavye** → “Bitti” toolbar; detay mevcut davranışı korunur.
