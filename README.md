# Shelfie

Kişisel film, dizi, kitap ve oyun kataloğu: puanla, yorumla, kendi sırana diz, listeler kur.
iOS istemci (SwiftUI), REST API (Java 26 / Spring Boot 4.2) ve PostgreSQL 18. Yerel çalışır:
backend Mac'te, uygulama kişisel iPhone'da; mağaza yayını yok.

**Durum:** Walking skeleton, auth (0003), katalog/kütüphane (0004), detay + puan/yorum (0005),
artı/eksiler (0006), otomatik listeler (0007) ve En İyiler (0008) tamamlandı. Açık: VoiceOver/AX5
turu B-11, karanlık tema B-13, şifre sıfırlama B-8, dağıtım öncesi TMDB/RAWG attribution lisansı
B-14. Sıradaki ürün dilimi: özel listeler; oluşturma ekranı tasarımı ayrı karar.

## Çalıştırma

### Backend (Mac)

```sh
export JWT_SECRET="$(openssl rand -base64 32)"   # en az 32 byte, repo'ya yazılmaz
docker compose up -d db
./mvnw spring-boot:run
```

- API: `http://127.0.0.1:8080`; sağlık: `GET /v1/health`.
- Telefondan erişim için: `SERVER_ADDRESS=0.0.0.0 ./mvnw spring-boot:run` ve Mac'in LAN IP'sini
  kullan (aynı Wi-Fi; port yönlendirme yok).
- Testler: `./scripts/check` (Testcontainers için Docker, iOS için Xcode).

### iOS

- `ios/Shelfie.xcodeproj` (kaynak: `ios/project.yml` + XcodeGen). Bu makinede `API_BASE_URL`
  `http://Altan-MacBook-Pro.local:8080`; `.local` çözümlenmezse Mac IP'sini kullan.
- Ücretsiz Apple ID kişisel imza yeterli; uygulama 7 günde bir yeniden imzalanmalı. iPhone'da
  Developer Mode ve yerel ağ izni gerekir.
- İlk açılışta kurulum (e-posta, kullanıcı adı, parola); sonrasında parola veya Face ID.
- Yerel ağ HTTP'dir; TLS backlog B-7. Ev ağı dışına açma.

## Katalog API anahtarları

Anahtarlar env'de değil, yerel PostgreSQL'deki **`parameters`** tablosundadır. Backend her
sağlayıcı çağrısında DB'den okur; değişiklik için restart gerekmez. V4 migration tabloyu oluşturur.

```sql
INSERT INTO parameters (name, value) VALUES
  ('tmdb_access_token', '<v4 Read Access Token>'),
  ('rawg_api_key', '<RAWG API Key>')
ON CONFLICT (name) DO UPDATE SET value = EXCLUDED.value;
```

- `tmdb_access_token` — zorunlu (TMDB v4 Read Access Token)
- `rawg_api_key` — zorunlu (RAWG)
- `open_library_user_agent` — opsiyonel; yoksa `Shelfie/0.1 (personal catalog)`
- Tablo 3 kolon: `id`, `name`, `value`; değerler düz metindir, API'ye/loga çıkmaz.
- Anahtar yoksa ilgili sağlayıcı uyarıyla atlanır; Open Library anahtarsız çalışır.
- `JWT_SECRET` auth için env'de kalır.

## Komutlar

- `./scripts/doctor` — çalışma alanı sağlığı
- `./scripts/check` — tek doğrulama sözleşmesi (`--fast` iç döngü)
- `./scripts/residue` — check süreç/veri bırakıyor mu
- `./scripts/ios-test` — iOS birim + UI testi

## Yığın

Java 26 · Spring Boot 4.2 · Spring Security 7.2 (HS256 JWT, Argon2id) · Maven Wrapper ·
PostgreSQL 18 · Flyway · JUnit 6.1 + Mockito + Testcontainers 2 · Spring Modulith 2.
iOS 18+ · Swift 6 · SwiftUI + MVVM · LocalAuthentication/Keychain; üçüncü taraf iOS bağımlılığı yok.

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

## Çalışma biçimi

Her iş önce spec olur (`specs/TEMPLATE.md`), plan insan onayı alır, ayrı bir oturum ajanı diff'i
inceler, "bitti" demek için `scripts/check` yeşil ve her kriter kanıtlı olmalıdır. Mode: **lite**.
`main` korumalıdır; yalnız PR + yeşil CI + merge commit ile birleşir (`docs/git.md`).
