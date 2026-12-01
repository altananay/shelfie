# ADR 0003 — Sign in with Apple + kısa ömürlü JWT + döndürülebilir refresh token

- Status: Superseded by ADR-0008
- Date: 2026-11-30

## Context
Hesaplar gerçek, veri kişisel ve çoklu cihazdan erişilecek. Parola saklamak istemiyoruz; Apple
platformunda giriş için doğal seçenek Sign in with Apple. Uzun ömürlü tek token, cihaz kaybında
veya token sızıntısında tüm hesabı riske atar.

## Decision
Tek giriş yolu Sign in with Apple'dır: iOS identity token alır, API bunu Apple JWKS ile doğrular.
API kendi EdDSA imzalı access JWT'sini 15 dakika için üretir. Refresh token opak, 32 byte
rastgele bir değerdir; veritabanında yalnız SHA-256 özeti tutulur, 30 gün geçerlidir, cihaz
başınadır ve her kullanımda döner; eski token yeniden kullanılırsa oturum iptal edilir.
`DELETE /v1/account` hesabı ve tüm oturumları hard delete eder.

## Consequences
- Parola saklanmaz, parola sıfırlama/e-posta gönderimi yoktur; saldırı yüzeyi küçülür.
- Cihaz bazlı iptal ve hesap silme mümkündür; Apple'ın uygulama içi hesap silme şartı karşılanır.
- Maliyet: Apple'a bağımlılık (giriş akışı ve anahtar yönetimi), imza anahtarı ve JWKS önbelleği,
  refresh rotasyonu ve reuse detection kodunun doğru yazılması; e-posta/parola ile giriş yok.
- Access token kısa ömürlü olduğu için istemci sessiz yenileme yapmak zorundadır (401 → refresh).

## Alternatives considered
- **Tek uzun ömürlü JWT**: en az kod; sızıntıda uzun süre geçerli, cihaz iptali yok (reddedildi).
- **E-posta + parola (Argon2id)**: Apple zorunluluğu yok, ama parola sıfırlama, e-posta altyapısı
  ve sızıntı yükü getirir (reddedildi).
- **Cihaz başına anonim token**: en basit; çoklu cihaz ve hesap kurtarma hedefiyle çelişir
  (reddedildi).

## Revisit triggers
- Android/web istemci gelir ve SIWA tek başına yetmez.
- Apple giriş politikası veya App Store kuralları değişir.
- Kurumsal SSO / aile paylaşımı gerekir.
