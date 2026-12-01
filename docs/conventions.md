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

## Error handling
- RFC 9457 `application/problem+json`: `type`, `title`, `status`, `detail`, `instance`, `code`.
- `code` değişmez ve SCREAMING_SNAKE'dir: `LIBRARY_ENTRY_EXISTS`, `RATING_OUT_OF_RANGE`,
  `LIST_TYPE_MISMATCH`, `LIST_ITEM_ORDER_INVALID`, `SESSION_EXPIRED`, `PROVIDER_UNAVAILABLE`,
  `VALIDATION_FAILED`, `NOT_FOUND`, `FORBIDDEN`.
- iOS `code`'a göre yerel metin seçer; `detail` ayrıştırılmaz, kullanıcıya ham gösterilmez.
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
- URLSession cache → auth yanıtları `Cache-Control: no-store`; token'lar Keychain'de,
  `UserDefaults`'ta değil.
- JUnit sürüm karışımı → Boot 4.2 BOM'u Jupiter 6.1.3'ü yönetir; `junit-bom` elle override
  edilmez. Platform, Jupiter ve Vintage sürümleri birlikte yükseltilir; tek tek sürüm yazılmaz.
- Maven wrapper ilk koşuda bağımlılık indirir; CI'da `~/.m2` cache'i; `--offline` kullanılmaz.
- iOS ATS → simülatörden `http://127.0.0.1` çağrısı için `Info.plist` içinde
  `NSAllowsLocalNetworking` gerekir; yoksa URLSession isteği sessizce engellenir.
- Xcode projesi elle düzenlenmez: `ios/project.yml` + `xcodegen generate`; XcodeGen 2.49'un
  yerel paket referansı eksiğini `ios/scripts/patch-package-ref.py` postGen adımı kapatır.
