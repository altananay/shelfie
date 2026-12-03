# Spec 0003 — Auth design pass (iOS)

- Status: In progress
- Mode: lite
- Plan: `specs/plans/0003-plan.md`
- Self-critique: done

## Intent
Mevcut iOS auth ekranları işlevsel ama tasarım referanslarından uzak; kullanıcı hesap çubuğunu
ekranın ortasında görüyor (B-10). Bu dilimde `docs/design/ios/08-uye-ol.png` ve
`09-giris.png` tasarımlarını SwiftUI'ye uyguluyoruz: krem/turuncu palet, dört çubuklu marka,
etiketli alanlar, parola göster/gizle, üstte hesap çubuğu. Amaç görsel tutarlılık ve erişilebilirlik;
auth davranışı, token akışı ve backend değişmiyor. Şifremi unuttum/e-posta/yeni şifre ekranları
tasarımda kalır; B-8 backend'i olmadan uygulamaya bağlanmaz. Web auth bu dilimin dışındadır.

## Requirements
- R1 — Setup ve login ekranları `08-uye-ol` / `09-giris` tasarımlarının palet, tipografi, marka,
  alan ve düğme düzenini izler; krem zemin, turuncu ana eylem, koyu metin.
- R2 — Setup: e-posta, kullanıcı adı, parola, parola tekrarı; her iki parola alanında
  göster/gizle; alan bazlı yerel doğrulama hataları (e-posta, kullanıcı adı, parola, parola
  tekrarı); parola eşleşmeme mesajı korunur. Tek alanlı tasarımdan bilinçli sapma: parola
  tekrarı kalır (B-8 yok, yanlış yazım hesabı kilitleyebilir).
- R3 — Login: tek alanda e-posta veya kullanıcı adı, parola + göster/gizle, Face ID etkinse ikincil
  "Face ID ile giriş yap" düğmesi; yanlış kimlik, 429 ve Face ID iptal durumları görünür.
- R4 — "Şifremi unuttum", "Üye ol" ve "Giriş yap" çapraz bağlantıları bu dilimde gösterilmez:
  e-posta/kurtarma backend'i yok (B-8) ve tek hesap akışında setup/login zaten durum makinesiyle
  yönlendirilir. Ölü bağlantı/çalışmayan akış yok.
- R5 — Oturum açık kabukta hesap çubuğu (ad, e-posta, kişi simgesi) üst safe-area'da, içerik üstten
  başlar (B-10); menüdeki Face ID aç/kapat, çıkış ve hesabı sil davranışları değişmez.
- R6 — Auth ve oturum açık kabuk açık temadır; sistem karanlık modunda da krem palet kullanılır.
  Karanlık tema tasarımı ayrı iş (B-13).
- R7 — Erişilebilirlik: alan/düğme etiketleri, mantıklı VoiceOver sırası, Dynamic Type ile
  büyüme, renk dışı hata anlatımı, en az 4.5:1 metin kontrastı (B-11).
- R8 — Auth davranışı, API sözleşmesi, Keychain/Face ID, ViewModel durumları ve testler değişmez;
  yalnız sunum katmanı + tema bileşenleri eklenir.

## User experience
- Flow:
  - İlk açılış (hesap yok) → marka + "Hesap oluştur" → e-posta, kullanıcı adı, parola, parola
    tekrarı → "Hesap oluştur" → oturum açık kabuk.
  - Sonraki açılış (hesap var) → marka + "Tekrar hoş geldin" → e-posta/kullanıcı adı + parola →
    "Giriş yap"; Face ID etkinse Face ID ile açılış veya ikincil düğme.
  - Oturum açık → üstte hesap çubuğu; altında mevcut sağlık kabuğu; kişi menüsü.
- States:
  - **setup** — boş, odak, yerel doğrulama hatası (boş alan, parola eşleşmiyor), sunucu hatası,
    kaydetme (düğmede progress), başarı.
  - **login** — boş, yanlış kimlik/parola, 429 bekleme, Face ID iptal/başarısız/kullanılamıyor,
    parola göster/gizle, giriş yükleniyor.
  - **authenticated** — üst hesap çubuğu, menü açık, Face ID açık/kapalı, çıkış/silme onayı.
- Design reference: `docs/design/ios/08-uye-ol.png`, `docs/design/ios/09-giris.png`; hesap çubuğu
  için tasarım yok, mevcut kabuk + palet. `10-sifremi-unuttum.png`, `11-eposta-gonderildi.png`,
  `12-yeni-sifre.png` bu spec'te yalnız referanstır, uygulanmaz.
- Accessibility: VoiceOver etiketleri ("E-posta", "Kullanıcı adı", "Parola", "Parolayı göster"),
  Dynamic Type, kontrast, hata metni simgeyle de desteklenir; klavye/odak sırası alan sırasıyla.

## Constraints & out of scope
- **Out of scope:** şifre sıfırlama/e-posta gönderimi (B-8), web auth, karanlık tema (B-13),
  backend/API değişikliği, yeni auth davranışı, çoklu hesap, yeni e2e UI testi (mevcut 1 sağlık
  UI testi bütçesi korunur), üçüncü taraf UI bağımlılığı.
- **Sensitive area:** kimlik ekranları; davranış değişmediği için mevcut auth testleri korunur;
  görsel/erişilebilirlik değişikliği ayrı review edilir.
- **Tasarım sapmaları:** parola tekrarı alanı kalır; "Şifremi unuttum"/"Üye ol"/"Giriş yap"
  bağlantıları gizlenir. Gerekçe yukarıda.
- **Platform:** iOS 18+, Swift 6, SwiftUI; yeni asset gerekmez, marka SwiftUI şekilleriyle.
- **Doğrulama:** `scripts/check` + simülatör/telefon ekran görüntüleri; gerçek cihaz Face ID
  akışı değişmediği için mevcut VERIFY kanıtı geçerli, yeni görsel kanıt alınır.

## Acceptance criteria
- [ ] AC-1 — Setup ekranı krem/turuncu palet, dört çubuklu marka, etiketli e-posta/kullanıcı adı/parola/parola tekrarı ve göster/gizle ile görünür; boş alan ve eşleşmeyen parola yerel hata verir; başarılı kurulum oturum açar.
- [ ] AC-2 — Login ekranı aynı görsel dille e-posta/kullanıcı adı + parola + göster/gizle ve Face ID ikincil eylemini gösterir; yanlış kimlik ve 429 durumları okunur.
- [ ] AC-3 — "Şifremi unuttum", "Üye ol" ve "Giriş yap" ölü bağlantıları yoktur; `10–12` ekranları uygulamada açılmaz.
- [ ] AC-4 — Oturum açık kabukta hesap adı/e-posta/simge üst safe-area'da hizalıdır; menüde Face ID aç/kapat, çıkış ve silme onayı çalışır (B-10).
- [ ] AC-5 — Auth ve oturum açık kabuk sistem karanlık modunda da açık temadır; metin/düğme kontrastı en az 4.5:1.
- [ ] AC-6 — VoiceOver etiketleri ve sırası doğrudur; Dynamic Type büyütmesinde alan/düğme metni kırpılmaz; hata yalnız renkle anlatılmaz (B-11).
- [ ] AC-7 — Mevcut auth davranışı ve testleri değişmez; `scripts/check` yeşil; backend/API'de değişiklik yok.
- [ ] AC-8 — Simülatörde setup/login, sistem-dark/XL/increased-contrast görüntüleri; telefonda authenticated üst çubuk/menü, iki Face ID cold launch, hata durumları ve VoiceOver/AX5 turu tamamlanır.

## Definition of Done
- [ ] Every acceptance criterion mapped to proof (test or reproducible observation)
- [ ] `scripts/check` green
- [ ] Independent review done; real findings fixed, noise rejected with written rationale, deferred ones in `specs/backlog.md`
- [ ] Docs / ADRs updated if behavior or architecture changed
- [ ] Spec moved to `specs/done/` (it becomes immutable there)

## Scorecard (fill at ship — honest numbers make the process improvable)
| Metric | Value |
|---|---|
| Spec revisions | |
| Fix rounds | |
| Review findings: real / noise / deferred | |
| Regressions introduced | |
| Bugs escaped to production | |
