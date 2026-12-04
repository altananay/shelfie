# Conventions

## Language
- Chat: tr · Documents: tr. Protocol fields and template headings stay English (the gates and
  `scripts/doctor` depend on them).
- Kod, API alanları, commit başlıkları ve test adları İngilizce; dokümanlar ve sohbet Türkçe.

## Format
- Java: Spotless + google-java-format (`./mvnw spotless:check` check içinde; düzeltmek için
  `./mvnw spotless:apply`). 2 boşluk girinti, 100 kolon, wildcard import yok.
- Swift: 2 boşluk girinti; Xcode 27.x ile gelen `swift-format` kuralları (yerel düzeltme
  `swift format --in-place --recursive ios`). `swift format lint --recursive ios` henüz
  `scripts/check` içinde değil (backlog B-3).
- JSON/API `camelCase`, veritabanı `snake_case`; SQL anahtar kelimeleri büyük harf. Dosya adları
  ASCII, küçük harf, tire ayraçlı.

## Naming
- Java: kök paket `com.shelfie.<module>`; sınıf `PascalCase`, metot `camelCase`; DTO'lar
  `XxxRequest` / `XxxResponse`; unit test `SubjectTest`, integration test
  `SubjectIntegrationTest` (`@Tag("integration")`).
- Swift: tip `PascalCase`, üye `camelCase`, kısaltma yok; ekran `XxxView`, ViewModel
  `XxxViewModel`, test `XxxViewModelTests`.
- Veritabanı: tablo çoğul `snake_case`, kolon `snake_case`, FK `<tablo>_id`, indeks
  `ix_<tablo>_<kolon>`, CHECK `ck_<tablo>_<kural>`.
- Dal ve commit: `docs/git.md`.

## Data rules
- Puan: `smallint` 0..100, `CHECK`; API'de `rating` 0..10 ondalık (JSON number, en çok 1 hane).
  Float/double asla; 8.5 = 85.
- Zaman: `timestamptz` UTC; API ISO-8601 (`2026-11-30T12:00:00Z`); Java `Instant`; `Date` ve
  `LocalDateTime` yok.
- Enum: metin + `CHECK`; sıra numarası yok; yeni değer migration ister.
- Nullability: `rating`, `review` nullable; `status` NOT NULL DEFAULT `planned`; `position`
  NOT NULL.
- Kimlik: UUID string; istemci üretmez, `uuidv7()` sunucuda üretilir.
- Metin: NFC normalize + trim; boş yorum `null`'a çevrilir; 2000 karakter sınırı sunucuda.
- Kapak: sağlayıcıdan gelen `https` URL; doğrulanır, istemciye ham gönderilir.
- Kimlik: e-posta ve kullanıcı adı `trim().lowercase()` ile normalize edilir; `lower()` üzerinde
  tekil indeks. Giriş tek alanda ikisinden biri kabul eder.
- Parola: yalnız Argon2id hash'i DB'de; API yanıtında/logda asla. Refresh token DB'de SHA-256
  özetiyle; ham token yalnız istemciye döner.

## Error handling
- RFC 9457 `application/problem+json`: `type`, `title`, `status`, `detail`, `instance`, `code`.
- `code` değişmez ve SCREAMING_SNAKE'dir: `INVALID_CREDENTIALS`, `ACCOUNT_EXISTS`,
  `INVALID_REFRESH`, `RATE_LIMITED`, `UNAUTHORIZED`, `LIBRARY_ENTRY_EXISTS`,
  `RATING_OUT_OF_RANGE`, `LIST_TYPE_MISMATCH`, `LIST_ITEM_ORDER_INVALID`,
  `PROVIDER_UNAVAILABLE`, `VALIDATION_FAILED`, `INVALID_REQUEST`, `PAYLOAD_TOO_LARGE`,
  `NOT_FOUND`, `FORBIDDEN`.
- Katalog kimliği `(provider, media_type, external_id)`; kütüphane durumu
  `planned|in_progress|completed|dropped`. Ekleme `provider + mediaType + externalId` taşır;
  başlık/kapak istemciden alınmaz.
- iOS `code`'a göre yerel metin seçer; `detail` yalnız `VALIDATION_FAILED` durumunda kullanıcıya
  gösterilir, diğer hata ayrıntıları ham gösterilmez.
- Doğrulama: 400 + `errors[]` (`field`, `code`). 401 oturum yok/expired; 403 sahiplik;
  404 yok; 409 çakışma; 422 iş kuralı; 429 hız sınırı; 503 sağlayıcı kullanılamıyor.
- Tek istisna → `ProblemDetail` eşlemesi tek yerde (`@RestControllerAdvice`); stack trace ve
  kişisel veri yanıta girmez.

## Known traps
- JPA lazy loading transaction dışında / N+1 → controller entity döndürmez, DTO projeksiyonu ya
  da `join fetch`; `spring.jpa.open-in-view=false`.
- Flyway checksum → uygulanmış migration düzenlenmez; düzeltme yeni `V...` dosyasıdır.
- `(list_id, position)` unique + yeniden sıralama → constraint `DEFERRABLE INITIALLY DEFERRED`
  değilse toplu UPDATE çakışır.
- Testcontainers → Docker daemon kapalıyken integration kırmızı; `requires docker info`;
  reuse kapalı (residue testi container bırakmasın).
- iOS ISO-8601 → `JSONDecoder.DateDecodingStrategy.iso8601` kesirli saniyeyi reddeder; kesirli
  saniyeli `ISO8601DateFormatter` + kesirsiz fallback kullan.
- SwiftUI `@Observable` → ViewModel `@MainActor`; `Task` içinde iptal kontrolü; `body` içinde
  ağ isteği yok.
- URLSession cache → auth istekleri `.reloadIgnoringLocalCacheData`; sunucu tarafında ayrı
  `no-store` başlığı v1'de yok; refresh token biyometrik Keychain'de, access yalnız bellekte.
- JUnit sürüm karışımı → Boot 4.2 BOM'u Jupiter 6.1.3'ü yönetir; `junit-bom` elle override
  edilmez. Platform, Jupiter ve Vintage sürümleri birlikte yükseltilir; tek tek sürüm yazılmaz.
- Maven wrapper ilk koşuda bağımlılık indirir; CI'da `~/.m2` cache'i; `--offline` kullanılmaz.
- Refresh reuse iptali → 401 fırlatmadan önce aile iptali commit etmeli; dış `@Transactional`
  rollback'i iptali geri alır. `RefreshTokenService.rotate` kendi transaction'ını yönetir.
- `JWT_SECRET` en az 32 byte değilse uygulama başlamaz; testler test sırrını test classpath'inde
  tutar, üretim sırrını asla repo'ya koymaz.
- Face ID Keychain okuması sistem biyometri istemini açar; birim testlerinde gerçek Keychain
  yerine `RefreshTokenStore` sahtesi kullanılır.
- iOS birim test host'u ağa çıkmaz: `XCTestConfigurationFilePath` guard'ı auth/health
  isteklerini durdurur; UI testleri kendi launch env'iyle bilinçli olarak açar.
- Yerel dağıtım HTTP'dir (TLS B-7); parola/token ev LAN'ında şifresiz taşınır, port yönlendirme
  yapılmaz.
- iOS ATS → simülatörden `http://127.0.0.1` çağrısı için `Info.plist` içinde
  `NSAllowsLocalNetworking` gerekir; yoksa URLSession isteği sessizce engellenir.
- Xcode projesi elle düzenlenmez: `ios/project.yml` + `xcodegen generate`; XcodeGen 2.49'un
  yerel paket referansı eksiğini `ios/scripts/patch-package-ref.py` postGen adımı kapatır.
