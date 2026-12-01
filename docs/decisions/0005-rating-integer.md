# ADR 0005 — Puan 0..100 tamsayı olarak saklanır

- Status: Accepted
- Date: 2026-11-30

## Context
Tasarım 8.5 ve 9.8 gibi tek ondalıklı puanlar gösteriyor. Kayan noktalı sayı ile saklama,
eşitlik/karşılaştırma hatalarına ve "9.799999" gibi değerlerin UI'a sızmasına yol açar; sıralama
ve eşitlik kuralları bu hataya duyarlıdır.

## Decision
Puan, veritabanında `smallint` 0..100 olarak saklanır (`CHECK (rating_points BETWEEN 0 AND 100)`).
API'de `rating` 0..10 aralığında JSON number olarak (en çok bir ondalık hane) taşınır; dönüşüm
sunucuda yapılır. UI bir ondalık gösterir (85 → 8.5). Puan opsiyoneldir ve durumdan bağımsızdır.

## Consequences
- Tam eşitlik ve deterministik sıralama; float yuvarlama hatası yok.
- Maliyet: her istemci 0..10 ↔ 0..100 dönüşümünü bilmek zorunda; 0,1'den ince değer ve 0,5
  dışındaki "yarım yıldız" içe aktarımları dönüştürülür. Okuma sırasında `/100.0` gerekir.
- API sözleşmesi tek ondalıktır; 8.55 gönderen istemci 422 `RATING_OUT_OF_RANGE` alır.

## Alternatives considered
- **`numeric(3,1)`**: okunabilir; ama API ve domain katmanında ondalık aritmetiği ve yuvarlama
  kuralları yine gerekir, tamsayıya göre daha fazla yüzey (reddedildi).
- **`double precision`**: en basit; eşitlik/sıralama hataları gerçek risk (reddedildi).
- **0,5 adımlı 0..20 tamsayı**: tasarımdaki 9.8 gösterilemez (reddedildi).

## Revisit triggers
- 0,1'den ince puan gerekir (ör. 8.75).
- Dış kaynaktan 100'lük olmayan ölçekli puan içe aktarımı gelir.
