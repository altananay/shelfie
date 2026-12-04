# ADR 0010 — Puan/yorum modeli

- Status: Accepted
- Date: 2026-12-05

## Context
Kütüphane detayında durum, 0–10 puan ve yorum birlikte düzenlenir. Tek hesap ve katalog başına
tek kayıt var; puanı olmayan kayıtlar da geçerli. Tasarım 8.5 gibi yarım puanları gösteriyor.

## Decision
- Puan **opsiyonel**, 0–10 arası ve **0,5 adımlı**; yorum opsiyonel, en fazla 2000 karakter.
- Puan/yorum `ratings` tablosunda **library_entry_id başına tek satır**; entry silinince cascade.
  Puan ve yorum ikisi de boşsa satır silinir. DB CHECK aralığı/adımı ve yorum uzunluğunu doğrular.
- `ratings` modülü tabloyu/servisi sahiplenir; `library` detay kompozisyonu ve Kaydet transaction’ı
  için `ratings`e bağımlıdır. Durum `library_entries`te kalır; Kaydet ikisini tek transaction’da
  günceller, sağlayıcı I/O yapmaz.
- Liste puanı döner; `sort=rating` v1’de filtreli kayıtlar + batch rating map ile uygulama
  tarafında sıralanır (kişisel ölçek). Puanı olmayanlar sonda.
- Artı/eksi listeleri bu modelin dışında; 0006.
- Eşzamanlı detay kayıtlarında **last-write-wins**; optimistic locking v1’de yok. Tek hesap ve
  düşük eşzamanlılık için kabul; çakışma tespiti gerekirse sonraki dilimde version/updated_at
  koşulu eklenir.

## Consequences
- Puanı olmayan kayıt “Puan verilmedi” gösterir; 0.0 gerçek bir puan olarak korunur.
- Rating satırı entry’ye bağlı; hesap silme/cascade tutarlı.
- Liste sıralaması büyük veri için ileride DB projection gerektirebilir.

## Alternatives
- Puanı `library_entries`e gömmek: daha basit ama ratings modülü/ileri istatistikler için dar.
- Ayrı rating API’si: tek Kaydet kullanıcı akışını iki isteğe böler; reddedildi.
- Tam sayı puan: tasarımdaki 8.5’i kaybeder; reddedildi.
