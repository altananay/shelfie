# ADR 0012 — Otomatik listeler

- Status: Accepted
- Date: 2026-12-06

## Context
Listeler sekmesi puanlanan ve izlenecek kayıtları türe göre gösterecek (06/04). Özel liste
oluşturma ve En İyiler ayrı dilimler; bu dilimde kalıcı liste modeli yok.

## Decision
- **Puanladıklarım** = `ratings.score IS NOT NULL`; **İzlenecekler** = `library_entries.status=planned`.
- Sayaçlar `GET /v1/lists/overview`; `lists` modülü `library`e bağımlı, yeni tablo yok.
- Liste detayları canlı kütüphane filtresidir: `GET /v1/library?rated=true` + tür/durum/sıra.
  Puanlı liste rating desc/newest; izlenecekler added desc.
- UI üç sekme (Kütüphane/Ara/Listeler). 06’daki “Özel Listelerim” ve “+ Yeni liste” bu dilimde
  gösterilmez; En İyiler 0008.

## Consequences
- Sayaç için 8 küçük sorgu/servis hesabı; kişisel ölçek. Rated filtresi tüm filtreli kayıtları
  yükleyip rating map ile süzer; büyümede DB projection gerekebilir.
- Liste içeriği otomatiktir; kullanıcı düzenleyemez/silmez. Detay değişiklikleri listeye yansır.
- Özel listeler geldiğinde `lists` modülü genişleyecek; otomatik listeler kalıcı model olmadan kalır.

## Alternatives
- 8 ayrı `/library` sayım çağrısı: hub için yavaş/gürültülü; reddedildi.
- Otomatik listeleri kalıcı tabloya yazmak: gereksiz senkronizasyon; reddedildi.
