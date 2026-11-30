# Git

## Branches
- `main` korumalıdır; doğrudan commit ve force-push yok. Tüm işler PR ile birleşir.
- Dal adı `<type>/<kebab-slug>`: `feat/`, `fix/`, `docs/`, `chore/`, `refactor/`, `test/`;
  örnek `feat/library-add`. Bir dilim = bir dal = bir spec (NNNN).
- Spec numarası eklenebilir: `feat/0012-library-add`. Bootstrap dalı `chore/bootstrap`.

## Commits
- Conventional Commits: `type(scope): subject` — `type` `feat|fix|docs|chore|refactor|test|perf`;
  konu İngilizce, emir kipi, ≤72 karakter.
- Bir commit bir concern taşır; gövde nedeni ve spec numarasını verir (`Refs: spec 0012`).
- Kırıcı değişiklik `!` ve `BREAKING CHANGE:` footer'ıyla işaretlenir.
- Üretilmiş dosyalar (BOM, wrapper) ayrı commit'te.

## Trivial changes
- Yazım, etiket ve yorum düzeyi değişiklikler dahil **her** değişiklik `specs/TEMPLATE.md`'den
  tam spec ister. `specs/TEMPLATE-mini.md` bu projede kullanılmaz (ADR-0004).
- Akış: `main`'den dal → spec (Draft → Approved) → plan onayı → build → bağımsız inceleme →
  `scripts/check` yeşil → PR → merge commit.
- Böylece ANEW'in TRIVIAL ve mini-spec şeritleri yerine tek şerit işler: istisna yok, izlenebilirlik
  tam.

## Pull requests
- PR içeriği: ne/niçin, spec bağlantısı, kriter ↔ kanıt tablosu, riskler, UI için ekran görüntüsü.
- Zorunlu: `./scripts/doctor` (CI'da `--strict`) ve `./scripts/check` yeşil; bağımsız inceleme
  raporu; triyaj kaydı.
- Birleştirme: **merge commit** (GitHub'ın varsayılan "Create a merge commit" yöntemi). Squash
  ve rebase merge yok. Dal merge sonrası silinir.
- `main`'e yalnız PR ile merge edilir; CI yeşil olmadan merge yapılmaz.

## Review
Üretici kendi işini doğrulamaz (AGENTS.md kural 3): ayrı oturum veya salt-okur ajan diff'i spec'e
karşı inceler; bulguları insan triyaj eder (gerçek / gürültü / ertele / araştır).
