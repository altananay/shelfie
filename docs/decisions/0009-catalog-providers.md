# ADR 0009 — Katalog metadata sağlayıcıları

- Status: Accepted
- Date: 2026-12-04

## Context
Kütüphane için film/dizi, kitap ve oyun metadata'sı gerekir. Üç ayrı alanın veri modeli ve
kimlik uzayı farklı; sağlayıcı anahtarları istemcide tutulmamalı, CI ağa çıkmamalı ve aynı eser
iki farklı kaynaktan gelirse katalogda çoğalmamalı.

## Decision
- Film/dizi **TMDB**, kitap **Open Library**, oyun **RAWG** üzerinden gelir. IGDB/Google Books
  sonradan adapter olarak eklenebilir.
- Tüm sağlayıcı çağrıları backend'den; anahtarlar `parameters` (id, name, value) tablosundan her
  çağrıda dinamik okunur (`tmdb_access_token`, `rawg_api_key`). Env kullanılmaz. Open Library
  anahtarsız; `open_library_user_agent` opsiyonel.
- Katalog kimliği `(provider, media_type, external_id)`. `media_type` seçicidir; TMDB film/dizi
  ID'leri çakışabildiği için ekleme isteği `provider + mediaType + externalId` taşır. İstemci
  başlık/kapak göndermez; backend sağlayıcı detayını çeker ve `catalog_entries`'e yazar.
- Sağlayıcı araması sonuçları normalize edilir; kısmi arızada başarılı sağlayıcıların sonuçları
  `warnings` ile döner, tümü arızalıysa 503. Ekleme sağlayıcı hatasında yarım kayıt bırakmaz.
- Metadata `catalog_entries`'te snapshot olarak saklanır; aynı kayıt tekrar eklenirse önbellek
  kullanılır. Arama sonuçları kalıcı önbelleklenmez.
- Arama sonucunda `creator` yalnız sağlayıcı verdiğinde doldurulur (kitap yazarı); film/dizi/oyun
  yönetmen/stüdyosu ekleme detayında gelir. UI alanı opsiyonel gösterir.
- RAWG anahtarı API sözleşmesi gereği outbound query'de taşınır; uygulama request URL'ini loglamaz,
  exception cause'ını dışarı vermez. Ters proxy/access-log kullanılmaması operasyonel gerekliliktir.
- **Ürün kararı (2026-12-05):** UI'da kaynak satırı/attribution gösterilmez; kullanıcı bunu
  açıkça istedi. TMDB/RAWG attribution koşulları için lisans riski kabul edildi; kişisel,
  dağıtılmayan kullanımda kalınmalı. App Store/dağıtım öncesi attribution yeniden eklenmeli
  veya sağlayıcı lisansı alınmalı.

## Consequences
- Sağlayıcı anahtarı sızsa bile iOS binary'sinde değildir; anahtar rotasyonu yalnız DB satırı
  güncellemesidir (restart gerekmez). Parametre değerleri DB'de düz metindir; yerel DB erişimi
  güven sınırıdır ve API'ye açılmaz.
- Sağlayıcı kesintisi tüm katalogu değil ilgili türü etkiler; UI uyarı gösterir.
- TMDB/RAWG anahtarı yoksa uygulama açılır, o sağlayıcı atlanır; canlı doğrulama anahtarla manuel.
- Metadata şeması sağlayıcı değişimlerine karşı adapter/fixture testleriyle korunur.

## Alternatives considered
- **IGDB**: daha iyi oyun verisi; Twitch OAuth ve token yönetimi ek yük (v1 için reddedildi).
- **Google Books**: daha geniş kitap kapsamı; API key/kota; tasarım Open Library diyor (reddedildi).
- **İstemciden doğrudan API**: anahtar sızıntısı ve CORS/ATT; reddedildi.

## Revisit triggers
- TMDB/RAWG kotası veya veri kalitesi yetmezse.
- Oyun kataloğu IGDB'ye taşınırsa.
- Ticari dağıtım/App Store yayını gündeme gelirse lisans/attribution yeniden değerlendirilir.
