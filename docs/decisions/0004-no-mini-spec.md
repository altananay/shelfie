# ADR 0004 — Mini-spec yok: her değişiklik tam spec ister

- Status: Accepted
- Date: 2026-11-30

## Context
ANEW varsayılanı, küçük değişiklikler için hızlı bir mini-spec şeridi (`specs/TEMPLATE-mini.md`)
ve yazım/etiket düzeyi işler için doğrudan commit seçeneği sunar. Proje sahibi, istisnasız
izlenebilirlik istedi: "trivial" sınıflandırması bir davranış değişikliğini gizleyebilir.

## Decision
Her değişiklik — yazım düzeltmesi dahil — `specs/TEMPLATE.md`'den tam spec ile başlar; akış
spec onayı, plan onayı, build, bağımsız inceleme ve yeşil `scripts/check` ile ilerler.
`specs/TEMPLATE-mini.md` bu projede kullanılmaz; ANEW'in TRIVIAL ve mini-spec şeritleri tam spec
şeridine yönlenir. Kural `docs/git.md` "Trivial changes" bölümünde kayıtlıdır.

## Consequences
- Tek süreç, istisna yok: hiçbir iş "çok küçük" diye denetimsiz geçmez; spec numarası tüm
  commit'lerde izlenebilir.
- Maliyet: yazım düzeltmesi bile spec açma/onay maliyeti taşır; tek geliştiricide sürtünme
  artabilir. Bu maliyet kabul edildi.
- ANEW'in mini-spec'e bağlı komutları (`/change` CHANGE şeridi, `/refactor`) tam spec kullanacak
  şekilde okunmalıdır; şablon dosyası silinmez (ANEW yapısı korunur), yalnız kullanılmaz.

## Alternatives considered
- **ANEW varsayılanı (TRIVIAL doğrudan commit, mini-spec)**: en hızlı; trivial sınıflandırması
  yanlış yapıldığında denetim boşluğu doğar (reddedildi).
- **Mini-spec her yerde**: tam spec'ten hafif, ama proje sahibi tek şablon istedi (reddedildi).
- **Doğrudan commit + CI**: en hızlı; kural 3 (üretici kendi işini doğrulamaz) fiilen delinir
  (reddedildi).

## Revisit triggers
- Spec açma süresi değişikliğin kendisinden sürekli daha uzun hale gelir.
- Ekip 2+ kişiye çıkar ve mini-spec şeridi yeniden değerlendirilir.
