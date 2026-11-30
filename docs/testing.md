# Testing

## Layers
| Layer | Tool | What it proves |
|---|---|---|
| unit | JUnit 5.14 + Mockito, `@Tag("unit")` | Domain kuralları (puan aralığı, liste sırası, durum) ve servis mantığı; Spring context yok. |
| integration | `@SpringBootTest` + Testcontainers 2 (`testcontainers-postgresql`, PostgreSQL 18) + MockMvc, `@Tag("integration")` | Gerçek şema ve Flyway, kısıtlar, SQL sıralaması, HTTP sözleşmesi (status + problem+json `code`). |
| component (iOS) | Swift Testing + `URLProtocol` stub | ViewModel davranışı: yükleme, boş, hata, dolu; form doğrulama; kullanıcı eylemleri. |
| e2e | yok | v1'de otomatik e2e yok (bütçe 0). |

Test sınıfları `*Test` (unit) ve `*IntegrationTest` (`@Tag("integration")`) adını taşır. Ayrım
surefire `-Dgroups=unit` / `-Dgroups=integration` seçicisiyle yapılır; test listesiyle değil.

## Two speeds, one contract
`./scripts/check --fast` iç döngüdür: format, build, unit. Tam koşu sözleşmedir: format, build,
unit, integration, iOS test. Yalnız `CHECK GREEN (full, …)` kanıttır; fast yeşil bir çalışma
durumudur. iOS adımları tam profildedir (simülatör yavaş; `--fast` onları atlar) — iOS
geliştirirken Xcode'un kendi testleri kullanılır.

## Resource hygiene
- Maven her adımda tek JVM açar ve çıkar; daemon yok. `~/.m2` önbellektir, süreç değildir.
- Testcontainers kendi PostgreSQL'ini açar ve kapatır (Ryuk açık, reuse kapalı); testler Compose
  veritabanına dokunmaz; adımlar arasında paylaşılan veritabanı yoktur.
- `xcodebuild test` simülatörü CoreSimulator üzerinden kullanır (launchd sahipliği); check'in
  çocuk süreci kalmaz. Kalan simülatör süreçleri residue raporunda `not from check` sayılır.
- Her adım kendi ürettiği veriyi temizler; `scripts/residue` iki profilde de kanıtlar.

## Determinism
- Saat: üretim kodunda `Instant.now()` yok; `Clock` bean enjekte edilir. Testlerde sabit saat
  (2026-01-01T00:00:00Z).
- Yerel ayar: testler `Locale.ROOT`, `TimeZone UTC`; CI `TZ=UTC`.
- Rastgelelik: test verisi sabit; testler sıradan bağımsız ve tekrar edilebilir.
- Ağ: testlerde gerçek HTTP yok; sağlayıcılar arayüz arkasında Mockito ile, iOS tarafında
  `URLProtocol` ile sahtelenir.
- Sıralama testleri: puan eşitliğinde `created_at`, sonra `id` tie-breaker'ı açıkça doğrulanır.

## The e2e budget
Yok — v1'de otomatik e2e yok (bütçe 0). XCUITest ilk sürümde pahalı ve kırılgan; kritik
"ekle → puanla → sırala" yolu integration ve ViewModel testleriyle kanıtlanır. Bir kullanıcı
yolculuğu başka türlü kanıtlanamazsa (ör. mağaza kabulü), XCUITest ayrı bir spec olarak açılır;
önce ADR yazılır.

## Evidence
- Kanıt repo'ya kopyalanmaz, referanslanır. UI kriterleri için ajan simülatör ekran görüntüsünü
  repo dışında yakalar; insan SHIP kapısında bakar.
- Kırmızı kanıt: kriterin gerçekten sınandığını göstermek için kodu kasıtlı kır, testin kırmızı
  olduğunu göster, geri al (hassas alanlarda zorunlu, `prompts/verify.md`).
- Planın `## Build evidence` bölümüne gerçek `./scripts/check` çıktısı ve koşan test sayısı yazılır.

## Full green in this project
Tam yeşil bu Mac'te `./scripts/check` ile üretilir; Docker (integration) ve Xcode (iOS) gerekir.
GitHub CI ikiye bölünür: `ubuntu` arka uç adımları, `macos` iOS adımları; GitHub'ın macOS
runner'ında Docker olmadığı için integration orada koşmaz. Bu bölünme, adımlar ilk kez
etkinleştiğinde walking skeleton'ın PLAN kapısında R-13 olarak karara bağlanır.
