# ADR 0006 — Tek liste modeli: ranked ve collection aynı tablolarda

- Status: Accepted
- Date: 2026-11-30

## Context
"En İyiler" listeleri tek tür kabul eder, hedef boyutu 10/25/50'dir ve elle sıralanır. "Özel
listeler" tür karıştırabilir, boyutu serbesttir ve yine elle sıralanır. İkisi de aynı mekanikleri
kullanır: üye ekleme, sıra, sürükle-bırak, kütüphaneden silinince düşme.

## Decision
Tek `lists` tablosu (`kind = ranked | collection`) ve `list_items` üyeleri kullanılır.
`list_items` üzerinde `(list_id, item_id)` benzersizdir; `position` 0..n-1'dir ve
`(list_id, position)` kısıtı `DEFERRABLE INITIALLY DEFERRED` olarak tanımlanır (tek
transaction'da yeniden sıralama). Ranked listenin tek media type kısıtı ve hedef boyutu
application katmanında doğrulanır; collection'da tür serbesttir. Kütüphane kaydı silinince
`list_items` satırları cascade ile düşer.

## Consequences
- Ekleme/silme/yeniden sıralama ve cascade davranışı tek yerde yaşar; iki modelin kopyalanması
  yoktur.
- Ranked'e özgü kural (tek tür, hedef boyut) uygulama katmanındadır; veritabanı bunu tek başına
  zorlayamaz — integration testi bu kuralı kanıtlar.
- Maliyet: ranked listeye tür karıştırma denemesi ancak sunucu doğrulamasında yakalanır; `kind`
  filtresi tüm sorgularda dikkate alınmalıdır.

## Alternatives considered
- **Ayrı `ranked_lists` / `custom_lists` tabloları**: kavramsal ayrım net, ama position bütünlüğü,
  reorder ve cascade kuralları iki kez yazılır (reddedildi).
- **Sıralamayı puandan türetmek**: en az kod; tasarımdaki elle sürükleme ve puanın sırayı
  belirlememesi imkânsızlaşır (reddedildi).
- **Listeyi JSON kolonunda saklamak**: şema basit; üyelik sorguları, cascade ve kısıtlar kaybolur
  (reddedildi).

## Revisit triggers
- Listeler paylaşılır veya birden çok sahip kazanır (izin modeli gerekir).
- Ranked listede otomatik sıralama (puandan türetme) istenir.
- Liste üye sayısı kullanıcı başına on binleri aşar ve sıralama performansı sorun olur.
