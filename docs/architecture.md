# Architecture

Shelfie üç parçadan oluşur: iOS istemci (SwiftUI + MVVM), REST API (Java 26 / Spring Boot 4.2) ve
PostgreSQL 18. Tek deploy birimi, tek şema; arka uç modüler bir monolittir.

## Style
Modüler monolit. Spring Boot uygulaması beş iş modülüne ayrılır; her modül kendi
web/application/domain/persistence katmanlarını taşır ve package-by-feature düzenindedir.
Modüller arası çağrı senkron ve süreç içidir: JPA entity'leri modül dışına sızmaz, modüller
birbirini ID ve application servis arayüzü üzerinden çağırır. Sınırlar
`@ApplicationModule(allowedDependencies = …)` ile bildirilir ve `ApplicationModules.verify()`
testiyle zorlanır; ihlal CI'da kırmızıdır. Event-driven iletişim v1'de yoktur: silme cascade'i
ve tek puan kuralı senkron ve deterministik kalmalıdır.

## Modules
| Module | Responsibility | Owns |
|---|---|---|
| `accounts` | Yerel hesap, parola doğrulaması, oturumlar, token üretimi/iptali, hesap silme | `users`, `sessions`; JWT üretimi |
| `catalog` | TMDB/Open Library/RAWG arama/çözme, normalize eser snapshot'ı | `catalog_entries`, provider adapters |
| `library` | Kullanıcı-eser kaydı, durum, arama kompozisyonu, ekleme/listeleme | `library_entries`; `catalog`'a bağımlı |
| `ratings` | Puan/yorum + artı/eksi; puan entry başına tek, 0,5 adım | `ratings`; `library` tarafından kompoze edilir |
| `lists` | Otomatik sayaçlar + En İyiler ranked entries | `lists`; `catalog`+`library`e bağımlı |
| `shared` | Ortak tipler/altyapı: kimlik tipleri, `MediaType`, `Clock`, hata kodları, DB parametreleri | `parameters` |

İzinli bağımlılıklar:

- `accounts` → `shared`
- `catalog` → `shared`
- `library` → `catalog`, `shared`
- `ratings` → `library`, `shared`
- `lists` → `catalog`, `library`, `shared`
- `shared` → hiçbiri

## Boundaries
- **Yasak kenarlar:** `catalog` → `library|ratings|lists`; `library` → `ratings|lists`;
  `ratings` → `lists`; `lists` → `ratings`; `shared` → herhangi bir modül. `catalog` kullanıcı
  verisi okumaz.
- Modül, başka modülün `domain`/`persistence` paketlerine erişemez; yalnız kendi `application`
  API'sini sunar.
- Zorlama: `ModularityTests` içindeki `ApplicationModules.of(ShelfieApplication.class).verify()`
  `scripts/check` kapsamında koşar; döngü veya yasak kenar yapısal testi kırar.
- iOS: tek app hedefi + yerel SPM paketi `ShelfieKit` (DTO, API client, repository).
  `AuthRootView → AuthViewModel → AuthClient`; veri özellikleri ileride
  `View → ViewModel → Repository` kullanır. `URLSession` yalnız `ShelfieKit/Networking` ve
  `ShelfieKit/Auth` içinde. Feature klasörleri birbirinin ViewModel'ini import etmez; ortak
  kod `ShelfieKit`'e taşınır. Oturum: `AuthRootView` → `AuthViewModel` → `AuthClient`;
  refresh yalnız biyometrik Keychain'de (Face ID) veya bellekte; API adresi `API_BASE_URL`
  Info.plist değerinden gelir (simülatör varsayılanı `127.0.0.1`).

## Data
- PostgreSQL 18; veritabanı `shelfie`, şema `public` (Flyway varsayılanı). Migration aracı
  Flyway (`src/main/resources/db/migration`); dosya adı `V<N>__<module>_<change>.sql`
  (ör. `V1__users.sql`, `V2__auth.sql`).
- `users`: `id`, `email`, `username`, `password_hash` (Argon2id), `singleton` (tek satır kısıtı),
  `created_at`; e-posta/kullanıcı adı `lower()` üzerinde tekil indeks. `sessions`: cihaz
  ailesi, refresh özeti, son kullanma/rotasyon/iptal; `user_id` FK `ON DELETE CASCADE`.
- `catalog_entries`: sağlayıcı, medya türü, dış kimlik, başlık/yıl/yaratıcı/kapak, `jsonb`
  metadata, `fetched_at`; tekil `(provider, media_type, external_id)`. `library_entries`:
  kullanıcı + katalog, durum, eklenme/güncelleme; tekil `(user_id, catalog_id)`, kullanıcı
  silinince cascade.
- Birincil anahtarlar `uuid`, varsayılan `uuidv7()`; dış API'de string. Zamanlar `timestamptz`,
  UTC.
- Sahiplik: kullanıcıya ait her satır `user_id` ile bağlıdır (doğrudan ya da `library_entries`
  üzerinden). `catalog_entries` ortaktır, sahibi yoktur ve yalnız sunucu yazar.
- Silme: `library_entries` silinince `ratings` ve `list_items` `ON DELETE CASCADE`; hesap silme
  kullanıcının tüm satırlarını tek transaction'da siler.
- Sıralama: `list_items.position` tamsayı; `(list_id, position)` benzersiz ve
  `DEFERRABLE INITIALLY DEFERRED` (tek transaction'da yeniden sıralama).
- Eşzamanlılık: v1'de son yazan kazanır; çok cihazlı çakışma birleştirmesi yoktur (out of scope).

## Decisions
Mimari kararlar `docs/decisions/` altındadır: 0001 (stack), 0002 (modüler monolit ve sınırlar),
0003 (kimlik ve oturum), 0004 (mini-spec yok), 0005 (puan gösterimi), 0006 (tek liste modeli),
0007 (macOS `/bin/sh` uyumluluk yaması), 0008 (yerel parola auth; 0003'ü supersede eder).
