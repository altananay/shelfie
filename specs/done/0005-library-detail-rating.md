# Spec 0005 — Kütüphane detayı, puan ve yorum

- Status: Shipped
- Mode: lite
- Plan: `specs/plans/0005-plan.md`
- Self-critique: done

## Intent
Kullanıcı kütüphanedeki bir kayda dokunup detay ekranında durumunu, 0–10 puanını ve yorumunu
görebilmeli; tek Kaydet ile bunları güncelleyebilmeli. Kütüphane listesi puanı göstermeli ve
puana göre sıralanabilmeli. Bu dilim `03-detay-ve-puanlama` ve `01-kutuphane` tasarımlarını
uygular; `07` artı/eksi listeleri, `04–06` listeler/En İyiler 0006’ya kalır. Auth, katalog
arama/ekleme ve mevcut durum akışı değişmez.

## Requirements
- R1 — Kütüphane satırına dokunma detay ekranını açar; geri “Kütüphane”ye döner. Detayda kapak,
  başlık, tür/yıl/yaratıcı, durum çipleri, puan ve yorum bulunur.
- R2 — Durumlar mevcut dört değerdir: Planlandı, Devam ediyor, Bitirdim, Bıraktım; detayda
  değiştirilebilir. Mevcut kütüphane durum menüsü davranışı korunur.
- R3 — Puan 0–10 arası, **0,5 adımlı** ve opsiyoneldir; puan verilmediyse “Puan verilmedi”
  gösterilir. Puan kaydırıcısı ilk hareketle puanı set eder; “Puanı kaldır” ile temizlenebilir.
- R4 — Yorum opsiyonel, en fazla 2000 karakter; boşluklar trim edilir. Puan ve yorum birlikte
  veya ayrı ayrı kaydedilebilir; ikisi de boşsa rating satırı silinir.
- R5 — Tek **Kaydet** durum + puan + yorumu atomik günceller; hata halinde hiçbiri yarım
  kalmaz. Yetki sahibi olmayan/yok kayıt 404.
- R6 — Kütüphane listesi puanı gösterir; `Yeniye göre` (varsayılan) ve `Puana göre` sıralaması
  vardır. Puana göre sıralamada puanı olmayanlar sonda; eşit puanda yeni eklenen önce.
- R7 — Veri: V5 `ratings` tablosu; `library_entry_id` tekil, cascade; puan 0–10 ve 0,5 adım
  CHECK; yorum ≤2000 CHECK; en az puan veya yorum. `ratings` modülü sahiplenir; `library`
  modülü detay/kompozisyon için `ratings`e bağımlıdır.
- R8 — API: `GET /v1/library/{id}` detay; `PUT /v1/library/{id}` atomik güncelleme; mevcut
  `PATCH` durum ucu korunur; liste `sort=added|rating` alır; tümü auth.
- R9 — UI: 03/01 paleti, kaynak etiketi yok, iki sekme/üst hesap çubuğu korunur; boş/rating yok,
  kaydetme, hata, geri; VoiceOver etiketleri ve Dynamic Type; satır içeriği tek öğe.
  Detayda puan slider’ı yerel state ile akıcı; yorum klavyesinde “Bitti”; Ekle durum seçimi
  native Menu (kısa dokunuş Planlandı, uzun basış seçim).

## User experience
- Flow: Kütüphane → satıra dokun → Detay → durum/puan/yorum → Kaydet → geri.
- States:
  - **detay** — yükleniyor, hazır, puan yok, rating var, kaydetme, hata, 404.
  - **liste** — puan gösterimi, sıralama menüsü, rating yoksa “—”.
  - **doğrulama** — puan 0,5 dışı/0–10 dışı, yorum >2000; alan hatası.
- Design reference: `docs/design/ios/03-detay-ve-puanlama.png`, `01-kutuphane.png`.
  Tasarımdaki “İzliyorum/Bitti” yerine uygulamanın mevcut “Devam ediyor/Bitirdim” dili kullanılır;
  kaynak etiketi yoktur.
- Accessibility: puan kaydırıcısı değer/etiket, durum çipleri seçili durumu, Kaydet disabled/busy,
  Dynamic Type.

## Constraints & out of scope
- **Out of scope:** artı/eksi listeleri (`07`), `04–06` listeler/En İyiler, katalog metadata
  düzenleme, web, karanlık tema, yorumların listelenmesi/başka kullanıcı, çoklu hesap.
- **Veri:** PostgreSQL 18/Flyway; V5 mevcut V1–V4 üzerine. Rating tek satır/entry.
- **Test:** Testcontainers; iOS URLProtocol/ViewModel; canlı dış servis yok.
- **Kapsam:** 10 AC; artı/eksi 0006.

## Acceptance criteria
- [x] AC-1 — Kütüphane satırı detayı açar; detay alanları ve geri dönüş çalışır; yok kayıt 404.
- [x] AC-2 — Detayda durum dört değer arasında değiştirilir; mevcut liste durum menüsü bozulmaz.
- [x] AC-3 — Puan 0–10/0,5 adım; opsiyonel; “Puan verilmedi” ve “Puanı kaldır” davranışı.
- [x] AC-4 — Yorum opsiyonel ≤2000, trim; puan/yorum birlikte veya ayrı kaydedilir; ikisi boşsa satır silinir.
- [x] AC-5 — Tek Kaydet durum+puan+yorumu atomik günceller; hata yarım bırakmaz; 404/400.
- [x] AC-6 — Liste puanı gösterir; Yeniye/Puana göre sıralama; puan yok “—”, sonda; eşitlikte yeni önce.
- [x] AC-7 — V5 unique/CHECK/cascade; rating sahipliği; migration testleri.
- [x] AC-8 — API GET/PUT/list sort auth ve sahiplik; başka kullanıcı verisi yok.
- [x] AC-9 — UI 03/01, kaynak etiketi yok, iki sekme/hesap çubuğu; boş/rating yok/save/hata/geri; slider akıcı, klavye “Bitti”, Ekle Menu; VoiceOver/AX5/Dynamic Type turu **B-11**'de.
- [x] AC-10 — Mevcut auth/katalog/kütüphane testleri korunur; `scripts/check` yeşil; docs/ADR; kapsam dışı 0006.

## Verification
- `CHECK GREEN (full, 5 steps, 41 s) @7da5b16` — backend **105** (38 unit + 67 integration),
  iOS **98** (97 unit + 1 UI); review + QA + UX rounds clean, skip yok.
- V5 `ratings`: unique/cascade/CHECK; 0–10/0,5; optional review; atomic status+rating+review;
  list `sort=rating` nulls last/tie/pagination; clear→nil.
- Simülatör: `/tmp/shelfie-evidence/detail-sim-final2/01-detail-final.png`,
  `/tmp/shelfie-evidence/detail-sim/{02-library-rating,03-library-rated-sort}.png`,
  `/tmp/shelfie-evidence/uxfix-sim/{01-search-fast,02-add-status-menu,03-detail,
  04-detail-keyboard-closed,05-library-rating}.png`,
  `/tmp/shelfie-evidence/uxfix-clear/{01-clear-rating,02-library-after-clear}.png`.
- Telefon: `/tmp/shelfie-evidence/detail-phone/` (canlı TMDB/RAWG, 10/8.5 puan, sort, filtre);
  final telefon build'i ve VoiceOver/AX5/Dynamic Type **B-11**/manuel kapı.
- UX düzeltmeleri: 1,5 s soft arama deadline’ı + partial warning gizleme; native Ekle Menu;
  yerel slider state; klavye “Bitti”; clear→nil. Kaynak etiketi yok (lisans riski **B-14**).

## Definition of Done
- [x] Every acceptance criterion mapped to proof (test or reproducible observation)
- [x] `scripts/check` green
- [x] Independent review done; real findings fixed, noise rejected with written rationale, deferred ones in `specs/backlog.md`
- [x] Docs / ADRs updated if behavior or architecture changed
- [x] Spec moved to `specs/done/` (it becomes immutable there)

## Scorecard (fill at ship — honest numbers make the process improvable)
| Metric | Value |
|---|---|
| Spec revisions | 3 |
| Fix rounds | 5 |
| Review findings: real / noise / deferred | 17 / 1 / 2 |
| Regressions introduced | 1 |
| Bugs escaped to production | 0 |
