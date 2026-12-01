# Spec 0001 — Walking skeleton: sağlık, veritabanı ve iOS kabuğu

- Status: Shipped
- Mode: lite
- Plan: `specs/plans/0001-plan.md`
- Self-critique: done

## Intent
Shelfie'nin ilk dikey dilimi bir ürün özelliği değil, ürünün üzerine kurulacağı zemini
kanıtlamaktır: API'nin ayakta olduğunu, PostgreSQL'e ulaştığını ve iOS uygulamasının bu API ile
konuşabildiğini uçtan uca göstermek. Başarı, kullanıcının uygulamayı açtığında "bağlı" ya da
anlaşılır bir hata durumu görmesi; geliştiricinin de tek komutla tüm zinciri (biçim, derleme,
birim, entegrasyon, iOS) yeşile almasıdır. Kapsam bilinçli olarak dardır: kimlik, katalog,
kütüphane, puan, liste ve web bu dilimde yoktur. Bu ekran geçicidir; kütüphane ekranı gelince
kaldırılır. Böylece sonraki her spec, doğrulanmış bir araç zincirinin üstüne oturur.

## Requirements
- R1 — API, kendi durumunu ve veri deposunun erişilebilirliğini tek bir sağlık yanıtında bildirir.
- R2 — Veri deposu erişilebilirken sağlık yanıtı "sağlıklı"; erişilemezken "sağlıksız" olur ve bu iki durum ayırt edilebilir.
- R3 — Boş bir veritabanına ilk kez başlatıldığında şema otomatik kurulur; sonraki başlatmalar hatasız ve tekrarsız geçer.
- R4 — iOS uygulaması açılışta yükleme durumu gösterir; API ve veritabanı sağlıklıysa bağlı durumuna geçer.
- R5 — API'ye ulaşılamıyorsa ya da sağlık yanıtı sağlıksızsa iOS anlaşılır bir Türkçe hata mesajı ve yeniden deneme eylemi gösterir.
- R6 — Sağlık yüzeyi kimlik doğrulaması istemez ve yanıtı kullanıcıya/veritabanına ait iç bilgi sızdırmaz.
- R7 — Tek doğrulama komutu biçim, derleme, birim, entegrasyon ve iOS adımlarını gerçek kodla koşturur ve yeşil olur.
- R8 — CI, her PR'da bu zinciri koşar; sonuç yeşil olmadan birleştirme yapılmaz.

## User experience
- Flow: Uygulama açılır → yükleme → API ve veritabanı sağlıklıysa bağlı ekranı; aksi halde hata
  durumu ve "Yeniden dene" → yeniden deneme yeni bir sağlık isteği yapar.
- States:
  - **yükleniyor** — ilk açılışta ve her yeniden denemede.
  - **bağlı** — API ve veritabanı sağlıklı; iki bileşenin durumu ayrı satırlarda.
  - **API'ye ulaşılamıyor** — ağ hatası veya 5 saniyelik zaman aşımı.
  - **API ayakta, veritabanı sağlıksız** — ayrı, ayırt edilebilir mesaj.
  - **yeniden deneme** — yükleme durumuna döner; hata sürerse hata durumu korunur.
- Design reference: none — bu geçici ekranın akışı tasarımdır. Kalıcı kütüphane ekranı
  (`docs/design/01-kutuphane.png`) bu dilimin dışındadır.
- Accessibility: durum metinleri VoiceOver ile okunur; "Yeniden dene" düğmesinin erişilebilir adı
  vardır; metin Dynamic Type ile büyür; renk tek başına anlam taşımaz (metin + simge).

## Constraints & out of scope
- **Out of scope:** kimlik/oturum, katalog arama/ekleme, kütüphane, puan/yorum, artı/eksi,
  listeler, web istemcisi, çevrimdışı çalışma, push bildirim, üretim dağıtımı/hosting.
- **Cold start:** API veritabanı yokken başlamaz (Flyway şemayı başlangıçta ister); bu
  dayanıklılık backlog B-1'dedir. AC-2 yalnız boot sonrası DB kaybını kapsar.
- **Geçici ekran:** kütüphane ekranı gelince kaldırılır; bu spec kalıcı bir UX taahhüdü değildir.
- **Platform:** iOS 18+, Xcode 27, Swift 6, SwiftUI + MVVM; üçüncü taraf iOS bağımlılığı yok.
  Yalnız simülatör (imzalama ve gerçek cihaz kurulumu kapsam dışı).
- **Sunucu:** Java 26, Spring Boot 4.2, Maven Wrapper, PostgreSQL 18; entegrasyon testleri
  Testcontainers, yerel geliştirme Docker Compose.
- **Sensitive area: none** — kimlik, kişisel veri ve dış sağlayıcı anahtarı bu dilimde yok.
- **CI:** ubuntu arka uç + macOS iOS işleri; tam check yerelde kanıt (`docs/testing.md`).
- **Otomatik yenileme yok (G4):** v1 yalnız manuel "Yeniden dene"; uygulama ön plana gelince
  yenileme sonraki spec.
- **Split:** yok — tek yetenek (araç zincirini kanıtlamak), 8 kriter.

## Acceptance criteria
- [x] AC-1 — Veritabanı ayaktayken sağlık uç noktası 200 döner ve yanıt hem uygulamanın hem veritabanının sağlıklı olduğunu bildirir.
- [x] AC-2 — API bir kez başladıktan sonra veritabanı erişilemezse sağlık uç noktası 503 döner; yanıt sağlıksız durumunu ve veritabanı bileşenini adlandırır; süreç ayakta kalır.
- [x] AC-3 — Boş veritabanında uygulama başlatıldığında şema migration ile kurulur; ikinci başlatmada yeni migration uygulanmaz ve başlatma başarılı olur.
- [x] AC-4 — iOS uygulaması açılışta yükleme durumunu gösterir; API ve veritabanı sağlıklıysa bağlı durumuna geçer ve iki bileşenin durumunu gösterir.
- [x] AC-5 — API'ye ulaşılamadığında ya da sağlık yanıtı sağlıksız olduğunda iOS Türkçe hata mesajı ve "Yeniden dene" gösterir; yeniden deneme yeni bir istek yapar.
- [x] AC-6 — Sağlık yüzeyi kimlik istemez; yanıt gövdesi veritabanı adresi, sürüm, sır ya da kullanıcı verisi içermez.
- [x] AC-7 — `./scripts/check` tam profili biçim, derleme, birim, entegrasyon ve iOS test adımlarıyla yeşil döner.
- [x] AC-8 — PR'da CI doctor + arka uç + iOS işleriyle yeşil döner.

## Definition of Done
- [x] Every acceptance criterion mapped to proof (test or reproducible observation)
- [x] `scripts/check` green
- [x] Independent review done; real findings fixed, noise rejected with written rationale, deferred ones in `specs/backlog.md`
- [x] Docs / ADRs updated if behavior or architecture changed
- [x] Spec moved to `specs/done/` (it becomes immutable there)

## Scorecard
| Metric | Value |
|---|---|
| Spec revisions | 1 (AC-2 boot sonrasına daraltıldı) |
| Fix rounds | 3 (review 1, review 2, VERIFY UI gap) |
| Review findings: real / noise / deferred | 18 / 1 / 4 (B-1…B-4) |
| Regressions introduced | 0 |
| Bugs escaped to production | 0 (üretim dağıtımı yok) |
