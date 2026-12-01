# Security

## Authentication and sessions
- Tek giriş yolu Sign in with Apple. iOS `ASAuthorizationAppleIDProvider` ile identity token
  alır; API bunu Apple JWKS ile doğrular (`iss`, `aud`, `exp`, `nonce`) ve `sub` ile hesabı
  bulur/oluşturur.
- API kendi JWT'sini üretir: EdDSA (Ed25519) imzalı access token, 15 dk; `sub` = kullanıcı,
  `sid` = oturum. Anahtar çifti env'den gelir; `kid` ile döndürülür.
- Refresh token opak, 32 byte rastgele değerdir; DB'de yalnız SHA-256 özeti tutulur. 30 gün,
  cihaz başına, her kullanımda döner. Eski token yeniden kullanılırsa oturum iptal edilir
  (reuse detection).
- Çerez yok, CSRF yok (native istemci). `Authorization: Bearer`; token URL'de asla taşınmaz.
- `DELETE /v1/account`: kullanıcının tüm satırlarını ve oturumlarını tek transaction'da siler;
  geri dönüşsüzdür (Apple'ın uygulama içi hesap silme şartı).
- Kaba kuvvet/hız: giriş ve yazma uçlarında kullanıcı + IP başına token bucket; 429 +
  `Retry-After`.

## Secrets
- Repo'da sır yok. `.env` gitignore'da; `.env.example` yalnız anahtar adlarını taşır.
- Sunucu sırları ortam değişkeni: `APPLE_TEAM_ID`, `APPLE_CLIENT_ID`, `APPLE_KEY_ID`,
  `APPLE_PRIVATE_KEY`, `JWT_PRIVATE_KEY`, `JWT_PUBLIC_KEY`, `TMDB_API_KEY`, `RAWG_API_KEY`,
  `DB_URL`, `DB_USER`, `DB_PASSWORD`.
- Dış sağlayıcı anahtarları yalnız sunucuda; iOS binary'sine asla gömülmez. Open Library
  anahtar istemez.
- Loglarda token, `Authorization` başlığı, e-posta ve yorum metni yok; korelasyon için istek
  kimliği (`X-Request-Id`) tutulur.

## Dependencies
- Yeni runtime bağımlılığı ADR ister: gerekçe, alternatif, bakım durumu; onay olmadan eklenmez.
- Sürümler BOM'dan gelir; `pom.xml`'de rastgele sürüm yok; `-SNAPSHOT` yasak. Maven wrapper
  commit'li; JUnit ve Testcontainers sürümleri Boot BOM'undan gelir, elle pin yalnız ADR ile.
- Dependabot açık, otomatik birleştirme kapalı; güvenlik güncellemesi de normal incelemeden geçer.
- iOS: v1'de üçüncü taraf bağımlılık yok. Eklenirse aynı ADR kuralına tabidir.
- Lisans: MIT / Apache-2.0 / BSD uyumlu. GPL/AGPL yasak (dağıtım modeliyle uyumsuz).

## Personal data
- Saklanan: Apple `sub`, kullanıcının paylaştığı ad/e-posta, kütüphane kayıtları, puanlar,
  yorumlar, listeler, oturum kayıtları (cihaz adı, son kullanım).
- Erişim: yalnız sahibi. Her sorgu `user_id` ile filtrelenir; başka kullanıcının kimliğiyle
  istek 403/404 döner. `catalog_entries` kişisel veri değildir.
- Saklama: hesap silinene kadar. Silme anında hard delete; yedek/DR politikası üretim ortamı
  seçilince ADR ile tanımlanır (v1'de tanımlı değil).
- Dışa aktarma (export) v1 kapsamı dışındadır.

## Headers and transport
- Yalnız HTTPS (TLS 1.2+), HSTS. CORS yok (native istemci); yalnız JSON; `Content-Type`
  doğrulanır.
- Auth yanıtları `Cache-Control: no-store`; hata yanıtlarında stack trace yok.
- Gövde sınırı 32 KB; yorum 2000 karakter; istek zaman aşımı 10 s.
- Dış sağlayıcı çağrıları sunucudan yapılır; istemciye sağlayıcı URL'i verilmez.

## Reviews
- Her PR'da: yetki filtresi (`user_id`), IDOR, problem+json'da veri sızıntısı, log içeriği,
  yeni bağımlılık, migration'da hassas veri, hız sınırı kapsamı.
- Kimlik/oturum ve kişisel veri değişiklikleri hassas alandır: bağımsız inceleme zorunlu, her
  düzeltme turu yeniden incelenir (`docs/domain.md`, Sensitive areas).
