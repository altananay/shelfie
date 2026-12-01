# ADR 0007 — ANEW core'unda macOS `/bin/sh` (bash 3.2) uyumluluk yaması

- Status: Accepted
- Date: 2026-11-30

## Context
macOS'ın `/bin/sh` dosyası bash 3.2.57'dir; bu sürüm `case` bloklarını `$( … )` komut ikamesinin
içinde ayrıştıramaz (bilinen parser hatası). ANEW v1.24.1'in `scripts/check` ve `scripts/doctor`
dosyaları bu kalıbı kullanıyor; sonuç: doctor ve check `syntax error near unexpected token ';;'`
ile duruyor, `./scripts/check` hiç koşmuyor. Ubuntu CI'da `/bin/sh` dash olduğu için sorun
görünmüyordu. Bootstrap'ın VERIFY adımı bu yüzden bu Mac'te yürütülemedi; residue, check'i
`sh` ile çağırdığı için o da etkilenir.

## Decision
`scripts/check` ve `scripts/doctor` içindeki iki `case`-taşıyan döngü, komut ikamesinin dışına
fonksiyon olarak alınır (`scan_conf_plan`, `scan_requires`) ve `$(scan_conf_plan)` /
`$(scan_requires)` ile çağrılır. Mantık ve çıktı değişmez; yalnız ayrıştırma bağlamı değişir.
Yamalar dosya içinde "portability" yorumuyla işaretlenir. `scripts/residue` ve `scripts/selftest`
değişmez.

## Consequences
- `./scripts/doctor`, `./scripts/check` ve `./scripts/residue` stock macOS'ta çalışır; tek komut
  sözleşmesi korunur, CI (ubuntu/dash) etkilenmez.
- Yama `anew-template` deposuna taşındı (düzeltme `6541c86`, taban sürümü `b427a8e` ile
  **v1.24.2**); şablondan üretilen projeler yamayı doğuştan taşır. Bu proje de v1.24.2'ye
  senkronlandı; `scripts/check` ve `scripts/doctor` hash'leri şablonla birebir aynıdır.
  Resmî ANEW sürümüne göre sapma yalnız o depoda sürer; oradan bir güncelleme gelirse bu iki
  dosya yeniden karşılaştırılmalıdır.
- Doğrulama: `scripts/selftest` içindeki tüm `check` ve `doctor` senaryoları geçti (268 passed).
  Kalan 12 `residue` senaryosu bu makinenin sandbox'ında `/bin/ps` engellendiği için koşamadı
  (`Operation not permitted`); yamayla ilgisi yok, proje davranışı değil.

## Alternatives considered
- **Core'a dokunmamak, `dash scripts/check` ile koşmak**: repo temiz kalırdı; ama günlük komut
  ikinci bir ada bölünür ve her macOS makinesinde `dash` bulunmaz (reddedildi).
- **Bash 5 kurup shebang'leri `#!/usr/bin/env bash` yapmak**: bu makinede Homebrew yok; başka
  makinelerde de garanti etmez, `/bin/sh` yine bash 3.2 kalır (reddedildi).

## Revisit triggers
- ANEW yeni sürümü bu hatayı upstream'de düzeltir; yama kaldırılır.
- ANEW upgrade yamayı ezerse yeniden uygulanır veya bu ADR revize edilir.
- macOS `/bin/sh` değişir ya da proje Linux konteynerinde geliştirilmeye başlar.
