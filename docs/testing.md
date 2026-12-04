# Testing

## Layers
| Layer | Tool | What it proves |
|---|---|---|
| unit | JUnit 6.1 + Mockito, `@Tag("unit")` | Domain kuralları (puan aralığı, liste sırası, durum) ve servis mantığı; Spring context yok. |
| integration | `@SpringBootTest` + Testcontainers 2 (`testcontainers-postgresql`, PostgreSQL 18) + MockMvc, `@Tag("integration")` | Gerçek şema ve Flyway, kısıtlar, SQL sıralaması, HTTP sözleşmesi (status + problem+json `code`). |
| component (iOS) | Swift Testing + `URLProtocol`/sahte protokoller | ViewModel davranışı: auth durumları, Face ID aç/kapat, yükleme/boş/hata/dolu. |
| e2e (tek kritik yol) | XCUITest (simülatör) | "Yeniden dene": hata → dokun → bağlı (1 test). |

Test sınıfları `*Test` (unit) ve `*IntegrationTest` (`@Tag("integration")`) adını taşır. Ayrım
surefire `-Dgroups=unit` / `-Dgroups=integration` seçicisiyle yapılır; test listesiyle değil.

## Two speeds, one contract
`./scripts/check --fast` iç döngüdür: format, build, unit, integration. Tam koşu sözleşmedir:
format, build, unit, integration, iOS test. Yalnız `CHECK GREEN (full, …)` kanıttır; fast yeşil bir çalışma
durumudur. iOS adımı tam profildedir ve `./scripts/ios-test` ile koşar (mevcut iPhone simülatörünü seçer,
DerivedData'yı `.build/ios` altında tutar); `--fast` onu atlar.

## Resource hygiene
- Maven her adımda tek JVM açar ve çıkar; daemon yok. `~/.m2` önbellektir, süreç değildir.
- Testcontainers kendi PostgreSQL'ini açar ve kapatır (Ryuk açık, reuse kapalı); testler Compose
  veritabanına dokunmaz; adımlar arasında paylaşılan veritabanı yoktur.
- `xcodebuild test` simülatörü CoreSimulator üzerinden kullanır (launchd sahipliği); check'in
  çocuk süreci kalmaz. CoreSimulator/OS süreçleri PPID 1 nedeniyle residue'da OS notuna düşer
  (aşağıdaki macOS notu).
- Her adım kendi ürettiği veriyi temizler; `scripts/residue` iki profili de ölçer (aşağıdaki
  macOS notu: OS hizmetleri yanlış pozitif üretebilir).
- macOS: build sırasında Spotlight (`mdworker_shared`) ve bazı sistem hizmetleri PPID 1 (launchd)
  ile doğar; residue parent-1 süreçlerini "check'in" saydığı için bunları yanlışlıkla bulgu olarak
  raporlayabilir. Check sonrası proje süreci (java, mvnw, xcodebuild, postgres) kalmadıysa söz
  konusu süreçler OS'a aittir; workspace'i Spotlight Privacy'ye eklemek in-place ölçümü temizler.

## Determinism
- Saat: üretim kodunda `Clock` bean enjekte edilir; rate-limit testleri sabit saati ilerletir.
  Token testi decoder sistem saatiyle doğruladığı için `Instant.now()`a yakın bir an kullanır;
  `Thread.sleep` yok.
- Yerel ayar: testler `Locale.ROOT`, `TimeZone UTC`; CI `TZ=UTC`.
- Rastgelelik: test verisi sabit; testler sıradan bağımsız ve tekrar edilebilir.
- Ağ: testlerde gerçek HTTP yok; sağlayıcılar arayüz arkasında Mockito ile, iOS tarafında
  `URLProtocol`/sahte protokollerle sahtelenir. Katalog adapter'ları JDK `HttpServer`/fixture
  ile; CI gerçek TMDB/Open Library/RAWG çağırmaz. Auth entegrasyon testleri test JWT sırrı ve
  Testcontainers kullanır; hız sınırı birim testinde sabit `Clock` ile doğrulanır.
- Sıralama testleri: puan eşitliğinde `created_at`, sonra `id` tie-breaker'ı açıkça doğrulanır.

## The e2e budget
Tek kritik yol için 1 XCUITest: **"Yeniden dene"** (hata → dokun → bağlı). Test modu
`#if DEBUG` scripted provider kullanır; ağa çıkmaz, simülatörde ~5 sn sürer. Genel e2e bütçesi
0'dır; yeni bir uçtan uca yolculuk ancak ayrı spec + ADR ile eklenir.

## Evidence
- Kanıt repo'ya kopyalanmaz, referanslanır. UI kriterleri için ajan simülatör ekran görüntüsünü
  repo dışında yakalar; insan SHIP kapısında bakar.
- Kırmızı kanıt: kriterin gerçekten sınandığını göstermek için kodu kasıtlı kır, testin kırmızı
  olduğunu göster, geri al (hassas alanlarda zorunlu, `prompts/verify.md`).
- Planın `## Build evidence` bölümüne gerçek `./scripts/check` çıktısı ve koşan test sayısı yazılır.

## Full green in this project
Tam yeşil bu Mac'te `./scripts/check` ile üretilir; Docker (integration) ve Xcode (iOS) gerekir.
CI üç işe bölünür (karar: 2026-11-30, R-13; `.github/workflows/check.yml`):

- `doctor`: `./scripts/doctor --strict` (ubuntu).
- `backend`: `./scripts/check --fast` (ubuntu, Java 26 + Maven cache + Docker). `integration`
  `[fast]` etiketlidir, böylece format + build + unit + integration koşar (~1–1,5 dk).
- `ios`: `scripts/ios-test` (macOS). Bu komut `check.conf`'daki `ios-test` adımıyla aynı
  kaynaktır; iki yerde kopya yoktur.

iOS adımları tam profildedir; tam `./scripts/check` yerelde kanıttır. Hiçbir tek runner ikisini
birlikte koşamaz (ubuntu'da Xcode, GitHub macOS runner'ında Docker yok). `--fast` artık Docker
ister; daemon kapalıysa ön koşul kırmızı olur.
