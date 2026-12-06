# Backlog — deferred findings

Findings a human triaged as **defer**: real, but fixed later by decision (`workflows/feature-development.md`,
step 7). Nothing lands here without that decision; noise is rejected in the triage record, not parked here.

- A criterion moved out at the ship gate (R-08, `→ moved to B-<n>`) lands here too, by the
  human's ship decision; the entry names the spec and criterion.
- One entry per finding, newest last. Delete the entry in the commit of the work that closes it.
- An entry that grows into new behavior becomes a spec (`specs/active/`), not a fix.

<!-- Format (labels stay English):
- **B-<n>** — <finding, one line> — Source: spec <NNNN>, review round <n> (<file:line>) — Severity: <…>
  — Recommendation: <the reviewer's action> — Deferred by: <name>, <YYYY-MM-DD>, <why>
  A decision deferred at bootstrap (its REPORT) uses Source: bootstrap <YYYY-MM-DD>.
-->

- **B-1** — API veritabanı yokken başlayamıyor (Flyway cold start); 503 yalnız boot sonrası DB kaybında — Source: spec 0001, review round 1 (#10) — Severity: Low — Recommendation: Flyway connect-retries/gecikmeli migration veya hazırlık probu; deployment spec'inde ele al — Deferred by: altananay, 2026-12-01, walking skeleton kapsamı dışı.
- **B-2** — Dev varsayılan DB parolası (`shelfie`) env unutulursa sessizce kullanılıyor; compose artık 127.0.0.1'e bağlı — Source: spec 0001, review round 1 (#7) — Severity: Low — Recommendation: dev profili dışında parolasız başlatmayı fail-fast yap — Deferred by: altananay, 2026-12-01, üretim/hosting spec'ine bağlı.
- **B-3** — Swift format lint `scripts/check` içinde yok; `swift-format` kuralları yalnız konvansiyon — Source: spec 0001, review round 1 (#12) — Severity: Low — Recommendation: `swift format lint --recursive ios` adımını check.conf'a ekle — Deferred by: altananay, 2026-12-01, skeleton kapsamı dışı.
- **B-4** — XcodeGen 2.49.0 ve postGen yaması araç zincirine pinli değil; yeniden üretim CI'da koşulmuyor — Source: spec 0001, review round 1 (Info) — Severity: Info — Recommendation: sürümü `.xcodegen-version` ile sabitle, CI'da `xcodegen generate` + diff kontrolü — Deferred by: altananay, 2026-12-01.
- **B-5** — macOS'ta Spotlight/sistem hizmetleri PPID 1 ile doğup residue'da yanlış pozitif üretiyor — Source: spec 0001, BUILD (R-13) — Severity: Low — Recommendation: workspace'i Spotlight Privacy'ye ekle veya temiz ortamda ölç; residue testini zayıflatma — Deferred by: altananay, 2026-12-01, ortam kaynaklı.

- **B-6** — iOS CI işi bir kez 15 dakikada iptal oldu; yeniden koşuda geçti — Source: spec 0001 ship, PR #3 CI (2026-12-01) — Severity: Low — Recommendation: UI test/simülatör adımına `timeout-minutes` ve sınırlı bekleme ekle; gerekirse CI'da yalnız unit — Deferred by: altananay, 2026-12-01, flaky runner; tekrar ederse ele alınacak.
- **B-7** — Telefon–Mac taşıması ev LAN'ında HTTP; parola/token şifresiz — Source: spec 0002, clarify (2026-12-01) — Severity: Medium — Recommendation: yerel TLS (Caddy/mkcert + iPhone kök sertifika) veya özel tünel; LAN dışına açmadan önce zorunlu — Deferred by: altananay, 2026-12-01, yerel/kişisel kullanım.
- **B-8** — Parola sıfırlama akışı uygulanmadı; tasarımı hazır (`ios/10–12`, `web/w6-w8`) ve e-posta bağlantısı varsayıyor, backend'de SMTP/token yok — Source: spec 0002, clarify (2026-12-01) + design update (2026-12-04) — Severity: Low — Recommendation: ayrı spec: token üretimi/expiry/single-use, kullanıcı numaralandırmama, hız sınırı; SMTP/e-posta servisi veya yerel kurtarma kodu kararı; tasarım buna göre revize — Deferred by: altananay, 2026-12-01, v1 kapsamı.

- **B-9** — Ağ yokken/refresh başarısızken logout yerel oturumu kapatır ama sunucudaki refresh family'sini iptal edemez; family 30 gün kalabilir — Source: spec 0002 review round 2 (#9) — Severity: Low — Recommendation: kalıcı iptal kuyruğu (sonraki açılışta dene) veya kısa ömürlü oturum kontrolü; TLS/sunucu tarafı oturum doğrulama — Deferred by: altananay, 2026-12-01, offline v1; access 15 dk + doküman.

- **B-11** — VoiceOver/AX5 ekran okuyucu turu (setup/login/kütüphane/arama/detay/menü/klavye) hâlâ yapılmadı; Dynamic Type ve etiketler 0003/0004/0005'te kod düzeyinde doğrulandı — Source: spec 0002 AC-10 + spec 0003 AC-6 + spec 0004 AC-8 + spec 0005 AC-9 + spec 0006 AC-9 + spec 0007 AC-9 + spec 0008 AC-9 (2026-12-06) — Severity: Low — Recommendation: gerçek cihazda VoiceOver ile sıra/etiket turu; tasarım geçişi — Deferred by: altananay, 2026-12-05, 0004 kapsamı; sonraki erişilebilirlik geçişi.


- **B-14** — TMDB/RAWG kaynak etiketleri/attribution UI'dan kullanıcı kararıyla kaldırıldı; lisans koşulları için risk — Source: spec 0004 AC-8/AC-10 + ADR 0009 (2026-12-05) — Severity: Medium (dağıtım öncesi) — Recommendation: App Store/ticari dağıtım öncesi TMDB/RAWG attribution'ı yeniden ekle veya lisans al; kişisel/dağıtılmayan kullanımda kal — Deferred by: altananay, 2026-12-05, kişisel kullanım kararı.
- **B-15** — CI macOS simülatöründe bir kez “Application failed preflight checks / Busy” görüldü; kod/test değil runner flaky — Source: 0005 check @3dbf19c (2026-12-05) — Severity: Low — Recommendation: `scripts/ios-test` bilinen preflight/Busy hatasında simulator’ı resetleyip bir kez retry eder; yine olursa runner’ı yeniden çalıştır — Deferred by: altananay, 2026-12-05, CI gözlemi.
- **B-13** — Auth ve oturum açık kabuk için karanlık tema tasarımı yok; B-12 açık temayı sabitler — Source: spec 0003, clarify (2026-12-04) — Severity: Low — Recommendation: karanlık palet + sistem teması desteği; B-12 sonrası ayrı design pass — Deferred by: altananay, 2026-12-04, tasarım geçişi.
