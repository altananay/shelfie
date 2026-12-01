# Spec 0002 — Yerel hesap: e-posta/kullanıcı adı + parola, Face ID ile oturum

- Status: In progress
- Mode: lite
- Plan: `specs/plans/0002-plan.md`
- Self-critique: done

## Intent
Uygulama artık kişisel telefonda, ev ağındaki yerel backend'e bağlanarak kullanılacak; veri tek
bir yerel hesaba ait olmalı. Apple Developer ekibi ve mağaza olmadığı için Sign in with Apple
bırakıldı; yerine e-posta **veya** kullanıcı adı + parola ile kurulan tek hesap ve Face ID ile
hızlı oturum açma geliyor. Başarı: ilk kurulum bir kez yapılır, sonraki açılışlarda Face ID
(yoksa parola) ile oturum açılır, korumalı uçlar token ister ve hesap silme kalıcıdır. Kapsam
dışı: çoklu kullanıcı, açık kayıt, parola sıfırlama, web girişi ve TLS.

## Requirements
- R1 — İlk kurulumda tek hesap oluşturulur: e-posta, kullanıcı adı ve parola. İkisi de büyük/küçük harf duyarsız benzersizdir; sonraki kurulumlar reddedilir.
- R2 — Giriş, tek alanda e-posta **veya** kullanıcı adı + parola ile yapılır. Bilinmeyen kimlik ve yanlış parola aynı genel hatayı verir; hangi alanın yanlış olduğu sızdırılmaz.
- R3 — Başarılı giriş kısa ömürlü bir access token ve uzun ömürlü, döndürülebilir bir refresh oturumu verir; eski refresh yeniden kullanılırsa oturum iptal edilir.
- R4 — Korumalı uçlar geçerli access ister; eksik/süresi geçmiş token 401 döner. Sağlık ucu kimliksiz kalır.
- R5 — Çıkış yalnız o cihazın oturumunu iptal eder; refresh artık çalışmaz, diğer cihazların oturumu sürer.
- R6 — Face ID isteğe bağlıdır: giriş sonrası etkinleştirilirse refresh cihazda biyometrik korumalı saklanır; sonraki açılışta Face ID ile oturum açılır; iptal/başarısızlıkta parola girişine düşülür; çıkış ve hesap silme kaydı siler.
- R7 — Parola Argon2id ile saklanır; düz metin parola hiçbir yerde (DB, log, yanıt) bulunmaz.
- R8 — Hesap silme kalıcıdır: kullanıcı, oturumları ve kullanıcıya bağlı veriler silinir; sonraki giriş başarısız olur; cihazdaki Face ID anahtarı da silinir.
- R9 — Bir dakikada 5 hatalı giriş denemesinden sonra 429 ve bekleme bilgisi döner; kimlik/parola loglanmaz.
- R10 — E-posta ve kullanıcı adı ilk kurulumda sabitlenir; v1'de değiştirilemez ve parola sıfırlama yoktur (yerel; backlog).

## User experience
- Flow: İlk açılış → kurulum formu (e-posta, kullanıcı adı, parola) → oturum açık kabuk. Sonraki
  açılış → Face ID etkinse Face ID istemi; iptal/başarısızsa giriş ekranı (e-posta/kullanıcı adı +
  parola) → oturum açık kabuk.
- States:
  - **kurulum** — boş form, doğrulama hataları (biçim, benzersizlik), kaydetme.
  - **giriş** — yükleniyor, yanlış kimlik/parola, 429 bekleme, Face ID ile giriş düğmesi.
  - **Face ID** — istem, başarı, iptal, başarısız, cihazda kullanılamıyor/kapalı.
  - **oturum açık** — geçici sağlık kabuğu + hesap menüsü: çıkış, Face ID aç/kapat, hesabı sil.
  - **hesap silme** — geri dönüşsüz onay; silme sonrası kurulum ekranına dönüş.
- Design reference: none — auth için tasarım yok; akış ve durumlar tasarımdır. Kütüphane
  ekranı (`docs/design/01-kutuphane.png`) bu dilimin dışındadır.
- Accessibility: alan etiketleri ve hata metinleri VoiceOver ile okunur; Face ID düğmesinin
  erişilebilir adı vardır; Dynamic Type ile büyür; hata renk tek başına anlatmaz.

## Constraints & out of scope
- **Sensitive area: kimlik ve oturum** — parola, token ve kişisel veri; her modda clarify soruldu,
  her düzeltme turu yeniden incelenir, kriterler kasıtlı kırılmayla kırmızı kanıtlanır.
- **Out of scope:** çoklu kullanıcı/açık kayıt, parola sıfırlama, e-posta doğrulama, web girişi,
  TLS, Sign in with Apple, OAuth sağlayıcıları, 2FA, hesap bağlama, cihaz/oturum listesi, Face ID
  ile parolasız hesap oluşturma, kimlik alanlarını değiştirme.
- **Yerel dağıtım:** gerçek iPhone, ücretsiz Apple ID kişisel imza (7 günde bir yeniden imza);
  backend Mac'te `0.0.0.0` üzerinde, telefon ev LAN'ından HTTP ile bağlanır; iOS'ta yerel ağ izni
  ve `NSAllowsLocalNetworking`. TLS yok (risk bilinçli; backlog B-7). Simülatör yalnız otomatik
  testler/CI için.
- **Platform:** Java 26, Spring Boot 4.2, PostgreSQL 18, Maven; iOS 18+, Swift 6, SwiftUI; Face ID
  için LocalAuthentication (sistem), üçüncü taraf iOS bağımlılığı yok.
- **Tek hesap:** hesap tablosunda tek satır; uygulama katmanı ve DB kısıtı birlikte zorlar.
- **Kararlar (G3, G6–G9):** access HS256 (32 byte sır, env); Argon2id m=64 MiB, t=3, p=1;
  Face ID etkinse açılışta otomatik istem; manuel telefon kanıtı; hız sınırı 5/dk.
- **Backlog:** B-6 (iOS CI flake), B-7 (LAN TLS), B-8 (parola sıfırlama).
- **Karar:** ADR 0003 (SIWA) yerine yeni ADR ile yerel parola auth'u; `docs/security.md` ve
  `docs/domain.md` bu spec'te güncellenir.
- **Split:** yok — tek yetenek (yerel oturum açma); API ve iOS aynı dikey dilimin katmanları,
  10 kriter sınırında.

## Acceptance criteria
- [ ] AC-1 — İlk kurulum tek hesabı oluşturur; e-posta ve kullanıcı adı harf duyarsız benzersizdir; ikinci kurulum reddedilir.
- [ ] AC-2 — E-posta veya kullanıcı adı, farklı harf yazımlarıyla da olsa doğru parola ile giriş yapar; yanlış parola ve bilinmeyen kimlik aynı genel hatayı (401, aynı code) verir.
- [ ] AC-3 — Korumalı uç geçerli access olmadan ve süresi geçmiş token ile 401 döner; sağlık ucu kimliksiz 200 döner.
- [ ] AC-4 — Geçerli refresh yeni token çifti verir; kullanılmış refresh tekrar kullanılırsa oturum iptal edilir; süresi geçmiş refresh reddedilir.
- [ ] AC-5 — Çıkış yalnız o cihazın oturumunu iptal eder; refresh çalışmaz; aynı hesabın diğer cihaz oturumu sürer.
- [ ] AC-6 — Face ID etkinleştirilince refresh biyometrik Keychain'e yazılır; sonraki açılışta başarılı Face ID oturumu açar; iptal/başarısızlık parola girişine düşer; çıkış/silme kaydı siler.
- [ ] AC-7 — Parola Argon2id hash'i olarak saklanır; düz metin DB'de, logda ve API yanıtında yoktur.
- [ ] AC-8 — Hesap silme kullanıcıyı, oturumlarını ve kullanıcıya bağlı verileri kalıcı siler; sonraki giriş 401 olur; cihazdaki anahtar silinir.
- [ ] AC-9 — Bir dakikada 5 hatalı girişten sonra 429 ve bekleme bilgisi döner; kimlik ve parola loglanmaz.
- [ ] AC-10 — iOS kurulum/giriş/Face ID/silme durumları (yükleme, doğrulama hatası, yanlış kimlik, 429, Face ID iptal/başarısız/kullanılamıyor, silme onayı) görünür ve erişilebilirdir.

## Definition of Done
- [ ] Every acceptance criterion mapped to proof (test or reproducible observation)
- [ ] `scripts/check` green
- [ ] Independent review done; real findings fixed, noise rejected with written rationale, deferred ones in `specs/backlog.md`
- [ ] Docs / ADRs updated if behavior or architecture changed
- [ ] Spec moved to `specs/done/` (it becomes immutable there)
