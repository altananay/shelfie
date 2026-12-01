# Shelfie

Kişisel film, dizi, kitap ve oyun kataloğu: puanla, yorumla, kendi sırana diz, listeler kur.
Yalnız üç parça vardır: iOS istemci (SwiftUI), REST API (Java 26 / Spring Boot 4.2) ve
PostgreSQL 18. Web ya da Android istemci yoktur; sosyal özellik yoktur.

**Durum:** Walking skeleton aktif: API sağlık ucu, PostgreSQL şeması ve iOS kabuğu.
Ürün özellikleri (auth, katalog, kütüphane, puan/yorum, listeler) sıradaki spec'lerde.

## Nerede ne var

| Ne | Nerede |
|---|---|
| Ürün dili ve iş kuralları | [`docs/domain.md`](docs/domain.md) |
| Modüller, sınırlar, veri modeli | [`docs/architecture.md`](docs/architecture.md) |
| Kod ve API sözleşmesi | [`docs/conventions.md`](docs/conventions.md) |
| Test katmanları, kanıt kuralı | [`docs/testing.md`](docs/testing.md) |
| Güvenlik duruşu | [`docs/security.md`](docs/security.md) |
| Dal/commit/PR kuralları | [`docs/git.md`](docs/git.md) |
| Kararlar (ADR) | [`docs/decisions/`](docs/decisions/) |
| iOS tasarım referansları | [`docs/design/README.md`](docs/design/README.md) |
| Komutların haritası | [`docs/commands.md`](docs/commands.md) |
| Ajan kuralları (kısa yol) | [`AGENTS.md`](AGENTS.md) |

## Doğrulama

- `./scripts/doctor` — çalışma alanı sağlığı (yapı, mod, dil, check.conf).
- `./scripts/check` — tek doğrulama sözleşmesi; `--fast` iç döngü, tam yeşil kanıttır.
- `./scripts/residue` — check arkasında süreç/veri bırakıyor mu.

`scripts/check.conf` adımları aktiftir: format, build, unit, integration ve iOS test.
Tam profil Docker (integration) ve Xcode (iOS test) ister; `--fast` iOS'u atlar.

## Yığın

Java 26 · Spring Boot 4.2 · Maven Wrapper · PostgreSQL 18 (Docker Compose) · Flyway ·
JUnit 6.1 + Mockito + Testcontainers 2 · Spring Modulith 2. iOS 18+ · Swift 6 · SwiftUI + MVVM,
üçüncü taraf iOS bağımlılığı yok.

## Çalışma biçimi

Her iş önce spec olur (`specs/TEMPLATE.md`), plan insan onayı alır, ayrı bir oturum ajanı diff'i
inceler, "bitti" demek için `scripts/check` yeşil ve her kriter kanıtlı olmalıdır. Mode: **lite**
— `/new-feature` aşamaları zincirler ve her kapıda sorar. Yazım düzeltmesi bile spec ister
(ADR-0004); `main` korumalıdır, yalnız PR + yeşil CI + merge commit ile birleşir (`docs/git.md`).
