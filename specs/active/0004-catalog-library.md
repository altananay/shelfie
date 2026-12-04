# Spec 0004 — Katalog arama/ekleme ve kütüphane

- Status: In progress
- Mode: lite
- Plan: `specs/plans/0004-plan.md`
- Self-critique: done

## Intent
Kullanıcı film, dizi, kitap ve oyunlarını tek kütüphanede toplamak istiyor; mevcut uygulama
yalnız auth ve sağlık ekranı. Bu dilimde Ara/Ekle akışını ve kütüphane listesini getiriyoruz:
TMDB (film/dizi), Open Library (kitap) ve RAWG (oyun) üzerinden arama, sonucu backend'de
detaylandırıp kataloğa ve kullanıcı kütüphanesine ekleme, kütüphanede tür/durum filtresi ve
durum güncelleme. Puan/yorum, listeler, sıralama ve web bu dilimin dışında. API anahtarları
yalnız backend env'inde; iOS hiçbir sağlayıcı anahtarı taşımaz.

## Requirements
- R1 — Katalog araması dört türü kapsar: film ve dizi **TMDB**, kitap **Open Library**, oyun
  **RAWG**. Sağlayıcı çağrıları yalnız backend'den yapılır.
- R2 — Arama tek alanda; `Tümü/Film/Dizi/Kitap/Oyun` filtresi; en az 2 karakter; debounce;
  normalize edilmiş sonuç: tür, başlık, yıl, yaratıcı (kitap yazarı; film/dizi/oyun için
  detay/ekleme metadata'sında geldiğinde), kapak, provider, external id, kütüphanede mi.
- R3 — "Ekle" istemciden `provider + mediaType + externalId` ve opsiyonel `status` alır (TMDB
  film/dizi ID'leri çakışabildiği için tür seçicidir); backend sağlayıcıdan taze/önbellekli detayı
  çeker, `catalog_entries`'e yazar ve kütüphaneye ekler: `status` yoksa **Planlandı**, verilmişse
  o durum. Tek dokunuş Planlandı; uzun basış durum menüsü açar. İstemcinin gönderdiği başlık/kapak metadata'sına
  güvenilmez.
- R4 — Kütüphane yalnız oturum sahibinin kayıtlarını listeler; tür ve durum filtresi; yeni eklenen
  üstte; boş durum; kapak yoksa baş harfli renkli blok.
- R5 — Durumlar: `Planlandı`, `Devam ediyor`, `Bitirdim`, `Bıraktım`; ekleme varsayılanı
  `Planlandı`; kütüphaneden durum güncellenir ve kalıcıdır.
- R6 — Aynı sağlayıcı kaydı ikinci kez eklenemez (`409 LIBRARY_ENTRY_EXISTS`); arama sonucu
  kütüphanede varsa "Eklendi" görünür.
- R7 — Sağlayıcı hatası: en az bir sağlayıcı yanıt verirse sonuçlar + `warnings`; hepsi başarısızsa
  `503 PROVIDER_UNAVAILABLE`; başarısız eklemede yarım catalog/library kaydı yok. Zaman aşımı 4 s.
- R8 — Sağlayıcı anahtarları **`parameters` (id, name, value)** tablosunda; backend her sağlayıcı
  çağrısında DB'den dinamik okur (cache yok), env kullanmaz. `tmdb_access_token`, `rawg_api_key`;
  Open Library anahtarsız, `open_library_user_agent` opsiyonel. Değerler iOS'ta, logda, hata
  yanıtında ve API'de yok; tablo yalnız yerel DB erişimiyle okunur/yazılır.
- R9 — iOS ana kabuğu iki sekme: **Kütüphane** ve **Ara**; Listeler/En İyiler bu dilimde yok (ölü
  sekme gösterilmez). Açık tema/auth kabuğu korunur; hesap menüsü erişilebilir.
- R10 — Veri bütünlüğü: `catalog_entries` `(provider, media_type, external_id)` tekil;
  `library_entries` `(user_id, catalog_id)` tekil; kullanıcı silinince kütüphane cascade; durum
  DB check.

## User experience
- Flow:
  - Oturum açık → **Kütüphane** sekmesi: tür filtresi, durum filtresi, kayıtlar; boşsa "Henüz bir
    şey eklemedin" + Ara'ya yönlendirme.
  - **Ara** sekmesi → arama alanı → tür filtresi → sonuç listesi → "Ekle" → kütüphaneye Planlandı
    olarak eklenir; "Eklendi" geri bildirimi.
  - Kütüphane kaydına dokunma yok (detay sonraki dilim); durum menüsüyle değiştirilir.
- States:
  - **arama** — boş (yönlendirme), yükleniyor, sonuç, sonuç yok, sağlayıcı uyarısı, tümü hata.
  - **ekleme** — ekleniyor, başarı, zaten var, hata.
  - **kütüphane** — yükleniyor, boş, filtreli boş, liste, hata.
  - **durum** — güncelleniyor, başarı, hata.
- Design reference: `docs/design/ios/02-ara-ve-ekle.png` (arama), `01-kutuphane.png` (liste);
  kütüphane tasarımındaki puan sütunu 0005'e aittir, bu dilimde gösterilmez.
- Accessibility: arama alanı, filtre çipleri, Ekle/durum düğmeleri VoiceOver etiketli; Dynamic
  Type; hata renk dışı metinle; liste satırları tek erişilebilirlik öğesi.

## Constraints & out of scope
- **Out of scope:** puan/yorum (0005), listeler/sıralama, katalog detay ekranı, web, IGDB/Google
  Books, çevrimdışı kuyruk, arka plan yenileme, metadata düzenleme, çoklu kullanıcı.
- **Provider kapsamı:** TMDB film+dizi, Open Library kitap, RAWG oyun. Anahtarlar ücretsiz kişisel
  kullanım; **UI'da kaynak etiketi/attribution gösterilmez (kullanıcı kararı); TMDB/RAWG
  lisans riski ADR 0009'da; ticari dağıtım/App Store öncesi yeniden değerlendirilecek.**
- **Veri:** PostgreSQL 18, Flyway; V3 katalog/kütüphane, V4 `parameters`. API offset pagination.
  Parametre değerleri yerel DB'de düz metin; DB erişimi güven sınırıdır, API'ye açılmaz.
- **Test:** CI'da gerçek sağlayıcı çağrısı yok; adapter'lar stub/fixture ile test edilir. Canlı
  doğrulama anahtarlarla manuel.
- **Kapsam sınırı:** 0004 tek dilim; 10 AC. Puan/yorum ve listeler ayrı spec.

## Acceptance criteria
- [ ] AC-1 — Tümü/Film/Dizi/Kitap/Oyun araması normalize sonuç döner; 2 karakterden kısa sorgu istek atmaz; boş/yükleniyor/sonuç yok durumları görünür.
- [ ] AC-2 — Film/dizi TMDB, kitap Open Library, oyun RAWG'den gelir; anahtarlar `parameters` tablosundan dinamik okunur; env/iOS/log/yanıt/API'de görünmez.
- [ ] AC-3 — "Ekle" provider+mediaType+externalId (+opsiyonel durum) ile çalışır; tek dokunuş Planlandı, uzun basış durum seçtirir; backend detayı çeker, catalog ve kütüphane kaydı oluşturur; istemci metadata'sına güvenmez.
- [ ] AC-4 — Aynı sağlayıcı kaydı tekrar eklenince 409 `LIBRARY_ENTRY_EXISTS`; aramada "Eklendi" durumu gösterilir; yarım kayıt oluşmaz.
- [ ] AC-5 — Kütüphane yalnız oturum sahibinin kayıtlarını tür/durum filtresiyle listeler; boş ve filtreli boş durumları; yeni eklenen üstte.
- [ ] AC-6 — Durum Planlandı/Devam ediyor/Bitirdim/Bıraktım arasında güncellenir, kalıcıdır; geçersiz durum 400 döner.
- [ ] AC-7 — Sağlayıcı kısmi hatasında başarılı sonuçlar + `warnings` döner; tümü başarısızsa 503 `PROVIDER_UNAVAILABLE`; başarısız ekleme catalog/library yazmaz.
- [ ] AC-8 — Ara/Ekle ve Kütüphane ekranları 02/01 tasarımlarının palet/düzenini izler; iki sekme; ölü Listeler/En İyiler sekmesi yok; kaynak etiketi/attribution UI'da yok (kullanıcı kararı); satır içeriği tek VoiceOver öğesi, ekle/durum eylemi ayrı öğe; Dynamic Type.
- [ ] AC-9 — Tüm katalog/kütüphane uçları auth ister; başka kullanıcı verisi sızmaz; kullanıcı silme kütüphane kayıtlarını cascade siler.
- [ ] AC-10 — V4 `parameters` (3 kolon) + katalog/kütüphane migration/tekil kısıtlar; `scripts/check` yeşil; adapter testleri ağsız; Open Library anahtarsız; UI kaynak etiketi yok (lisans riski ADR 0009'da).

## Definition of Done
- [ ] Every acceptance criterion mapped to proof (test or reproducible observation)
- [ ] `scripts/check` green
- [ ] Independent review done; real findings fixed, noise rejected with written rationale, deferred ones in `specs/backlog.md`
- [ ] Docs / ADRs updated if behavior or architecture changed
- [ ] Spec moved to `specs/done/` (it becomes immutable there)

## Scorecard (fill at ship — honest numbers make the process improvable)
| Metric | Value |
|---|---|
| Spec revisions | |
| Fix rounds | |
| Review findings: real / noise / deferred | |
| Regressions introduced | |
| Bugs escaped to production | |
