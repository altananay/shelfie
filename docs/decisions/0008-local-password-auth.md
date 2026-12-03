# ADR 0008 — Yerel parola kimlik doğrulaması (ADR 0003'ü supersede eder)

- Status: Accepted
- Date: 2026-12-01

## Context
Proje kişisel ve yalnız yerel çalışacak: backend Mac'te, istemci kişisel iPhone'da; App Store
yayını ve Apple Developer ekibi yok. Sign in with Apple bir entitlement ve imzalı App ID ister;
ekip olmadan gerçek giriş çalışmaz. Yine de veri tek bir hesaba ait olmalı ve çoklu cihaz
oturumu, hızlı yeniden giriş (Face ID) ve hesap silme gerekir.

## Decision
Tek yerel hesap: e-posta ve kullanıcı adı (ikisi de harf duyarsız benzersiz) + Argon2id
(m=64 MiB, t=3, p=1) parola. Giriş tek alanda e-posta veya kullanıcı adı + parola ile yapılır.
Access HS256 JWT (15 dk), refresh opak 32 byte, DB'de SHA-256 özeti, 30 gün, cihaz başına
family; her yenilemede rotasyon, eski token tekrar kullanılırsa family iptali. Çıkış o cihazın
family'sini iptal eder; hesap silme kullanıcıyı ve oturumları kalıcı siler. Face ID isteğe
bağlıdır: giriş sonrası refresh, `biometryCurrentSet` korumalı Keychain'e yazılır ve sonraki
açılışta biyometriyle açılır; ilk giriş her zaman parolalıdır. Giriş denemeleri kimlik+IP başına
5/dk ile sınırlıdır. Telefon–Mac yolu ev LAN'ında HTTP'dir; TLS yoktur (B-7).

## Consequences
- Apple ekibi/yayın servisi gerekmez; gerçek giriş ücretsiz kişisel imzayla telefonda test
  edilebilir (7 günde bir yeniden imza).
- Parola, token ve biyometrik oturum sunucu ve Keychain tarafında ayrı ayrı test edilebilir;
  Face ID'nin kendisi otomatik test edilemez (manuel kanıt).
- Maliyet: parola sıfırlama yok (B-8), TLS yok (B-7), JWT sırrı dağıtımı ve rotasyonu yok.
- HTTP, ev LAN'ında parola/token'ı şifresiz taşır; güvenilen ağ varsayımı ve port yönlendirme
  yasağı ile sınırlandırılır.

## Alternatives considered
- **Sign in with Apple**: en temiz kimlik, ama entitlement/imza/ekip gerektirir; bu ortamda
  gerçek giriş çalışmaz (reddedildi).
- **Tek profil + cihaz token'ı**: en basit; ama çoklu cihaz ve hesap silme/kimlik doğrulama
  anlamını yitirir (reddedildi).
- **Eşleştirme kodu (pairing)**: parolasız ve yerel; özel akış, kod yönetimi ve Face ID ile
  yeniden giriş için ek tasarım gerektirir (reddedildi).

## Revisit triggers
- App Store yayını veya Apple Developer üyeliği edinilir; SIWA yeniden değerlendirilir.
- Ev ağı dışına çıkılır veya TLS gerekir (B-7).
- Parola sıfırlama/çoklu kullanıcı ihtiyacı doğar (B-8).
- Face ID dışı biyometri veya cihazlar arası oturum yönetimi gerekir.
