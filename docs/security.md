# Security

## Authentication and sessions
- Yerel, tek hesap; Sign in with Apple yok (ADR 0008). E-posta ve kullanıcı adı harf duyarsız
  benzersizdir; parola Argon2id (m=64 MiB, t=3, p=1, 16 byte salt, 32 byte hash) ile saklanır.
- Giriş tek alanda e-posta **veya** kullanıcı adı + parola ile yapılır. Bilinmeyen kimlik ve
  yanlış parola aynı `401 INVALID_CREDENTIALS` yanıtını verir; bilinmeyen kimlikte de Argon2
  doğrulaması çalıştırılır (zamanlama farkını azaltır).
- Access HS256 JWT, 15 dakika; `JWT_SECRET` en az 32 byte (env; repo'da yok). Refresh 32 byte
  rastgele değer, DB'de yalnız SHA-256 özeti, 30 gün, cihaz başına family; her yenilemede rotasyon.
  Eski refresh tekrar kullanılırsa family iptal edilir; iptal, 401 dönmeden önce commit edilir.
- Çıkış yalnız o cihazın family'sini iptal eder. `DELETE /v1/account` kullanıcıyı ve oturumları
  kalıcı siler (FK cascade). Face ID anahtarı istemcide silinir. Access JWT stateless olduğu
  için çıkış/silme sonrası en fazla 15 dakika geçerli kalabilir; istemci access süresi
  dolmuşsa logout/delete öncesi bir kez refresh edip yeniden dener. Ağ yoksa çıkış yerel
  oturumu kapatır; sunucudaki refresh family'si iptal edilemez (B-9).
- Face ID isteğe bağlıdır: ilk giriş parolalıdır; etkinleştirilirse refresh,
  `kSecAccessControlBiometryCurrentSet` + `WhenUnlockedThisDeviceOnly` ile Keychain'e yazılır.
  Biyometri cihazda kalır; sunucu Face ID durumunu bilmez. Çıkış/silme anahtarı siler.
- Hız sınırı: kimlik + IP başına 1 dakikada 5 deneme; aşımda `429 RATE_LIMITED` +
  `Retry-After`. Deneme, parola doğrulamasından önce atomik olarak rezerve edilir; başarılı
  giriş pencereyi temizler. Map 4096 anahtarla sınırlıdır; dolduğunda yalnız süresi
  geçmiş pencereler temizlenir, yeni anahtar 429 alır — aktif bir penceresi evict edilmez.
- Yerel dağıtım HTTP üzerindedir (B-7): yalnız güvenilen ev LAN'ı, port yönlendirme yok, telefon
  ve Mac aynı ağda. Ağ dışına açılmadan önce TLS zorunludur.

## Secrets
- `JWT_SECRET` env değişkeni (32+ byte); `.env` gitignore'da, repo'da yok. Testler test sırrını
  yalnız test classpath'inde kullanır.
- TMDB/RAWG anahtarları ileride yalnız sunucu env'inde; Open Library anahtarsız.
- Apple/SIWA anahtarları kapsam dışı (ADR 0008); repo'da hiçbir sır yok.
- Loglarda token, parola, `Authorization` başlığı ve kullanıcı kimliği yazılmaz; yalnız sabit
  metinli olay türü yazılır.

## Dependencies
- Argon2 için BouncyCastle (`bcprov-jdk18on` 1.87), JWT için Spring Security 7.2 JOSE; sürümler
  BOM/pin ile sabit. Yeni runtime bağımlılığı ADR ister.
- Dependabot açık, otomatik birleştirme kapalı; güvenlik güncellemesi normal incelemeden geçer.
- iOS: v1'de üçüncü taraf bağımlılık yok; LocalAuthentication ve Security sistem çerçeveleri.
- Lisans: MIT / Apache-2.0 / BSD uyumlu; GPL/AGPL yasak.

## Catalog providers
- TMDB access token/RAWG anahtarı yalnız backend'in okuduğu `parameters` tablosunda; iOS, log,
  hata yanıtı ve API'de yok. Her çağrıda DB'den dinamik okunur; env kullanılmaz. Open Library
  anahtarsız; `open_library_user_agent` opsiyonel. Dış çağrılar HTTPS, 4 s provider timeout;
  arama fan-out 1,5 s soft deadline; sağlayıcı
  hatası anahtar/URL sızdırmadan `PROVIDER_UNAVAILABLE`'a eşlenir. Parametre değerleri DB'de düz
  metindir; DB erişimi güven sınırıdır, yedekler/erişimler korunmalıdır.
- Arama dışında kullanıcı kimliği sağlayıcıya gönderilmez; metadata sunucuda normalize edilir.
  UI'da kaynak etiketi/attribution gösterilmez (kullanıcı kararı); kişisel/dağıtılmayan kullanım.
  App Store/ticari dağıtım öncesi TMDB/RAWG attribution yeniden değerlendirilmelidir.
- Sağlayıcı sonuçları katalog snapshot'ına yazılır; istemci başlık/kapak gönderemez. CI gerçek
  sağlayıcıya çıkmaz; fixture/stub kullanır.

## Personal data
- Saklanan: e-posta, kullanıcı adı, Argon2id parola hash'i, oturum kayıtları (family, refresh
  özeti, son kullanma/rotasyon/iptal zamanları), kütüphane/puan/yorum/liste verileri.
- Erişim: yalnız hesap sahibi. API her sorguda `user_id` filtreler; tek hesap olduğu için başka
  kullanıcıya ait veri yoktur. `catalog_entries` kişisel veri değildir.
- Saklama: hesap silinene kadar. Silme anında hard delete; yerel yedek/DR politikası v1'de yok.
- Dışa aktarma (export) v1 kapsamı dışında.

## Headers and transport
- Yerel: `http://<mac-ip>:8080`; ATS `NSAllowsLocalNetworking` ve yerel ağ izni. LAN dışına
  açılmadan önce TLS 1.2+ zorunludur (B-7).
- Auth yanıtları istemcide cache'lenmez (`URLSession` `.reloadIgnoringLocalCacheData`);
  sunucu tarafında ayrı `no-store` başlığı v1'de yok. Hata yanıtlarında stack trace yok.
- Ayrıştırılan JSON gövdesi 32 KB (`RequestSizeLimitFilter`); chunked veya content-type taşıyıp
  uzunluğu bilinmeyen gövdeler 413 alır; content-type'sız gövde Spring tarafından 415 ile
  reddedilir, gövdesiz logout/delete geçer; yorum 2000 karakter; istemci istek zaman aşımı 5 s;
  sunucu tarafında ayrı istek zaman aşımı yok (Tomcat varsayılanı).
- Dış metadata çağrıları sunucudan; istemciye sağlayıcı anahtarı verilmez.

## Reviews
- Her PR'da: kimlik normalizasyonu, Argon2id, JWT sırrı/HS256, refresh rotasyonu ve reuse
  iptalinin commit edilmesi, hız sınırı, loglarda PII/parola olmaması, Keychain biyometrik erişim
  kontrolü, hesap silme cascade'i, yerel HTTP riski ve test host'unun ağa çıkmaması kontrol edilir.
- Kimlik/oturum ve kişisel veri değişiklikleri hassas alandır: bağımsız inceleme zorunlu, her
  düzeltme turu yeniden incelenir (`docs/domain.md`, Sensitive areas).
