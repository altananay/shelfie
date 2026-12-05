# Spec 0007 — Listeler: otomatik listeler

- Status: Shipped
- Owner: altananay
- Created: 2026-12-06
- Design: `docs/design/ios/06-listeler.png` (hub), `04-izlenecek-diziler.png` (liste detayı)
- Builds on: 0004 kütüphane, 0005 puan/yorum, 0006 artı/eksi

## Why
Kütüphane tek akışta büyüyor; kullanıcı **puanladıklarını** ve **izlenecek/okunacak/oynanacak**
kayıtlarını türe göre ayrı ekranlarda görmek istiyor. 06/04 tasarımları bu listeleri gösteriyor.

## Scope
- Üçüncü sekme **Listeler** (Kütüphane/Ara/Listeler; En İyiler 0008).
- **Puanladıklarım:** puanı olan kayıtların türe göre sayaçları ve listeleri.
- **İzlenecekler:** durumu `planned` olan kayıtların türe göre sayaçları ve listeleri.
- Otomatik liste detayı: başlık, alt başlık, satırlar, sayfalama, satır→mevcut detay, geri.
- `GET /v1/lists/overview` sayaçları; `GET /v1/library?rated=true` filtresi.
- **Kapsam dışı:** özel listeler/+ Yeni liste (07/08), En İyiler (0008), liste üyeliği ekleme/sıralama,
  not/richtext, başka kullanıcı, web. 06’daki “Özel Listelerim” bölümü ve “+ Yeni liste” butonu bu
  dilimde **gösterilmez** (ölü buton yok).

## Requirements
- **R1 — Hub:** Listeler sekmesi “PUANLADIKLARIM” ve “İZLENECEKLER” bölümlerinde dört tür için
  sayaç kartı; yükleme/hata/boş durum; auth; 06 paleti; kaynak etiketi yok.
- **R2 — Puanladıklarım:** yalnız `score IS NOT NULL` kayıtlar; tür başına sayaç; liste
  **puan azalan** (eşitlikte yeni önce, sonra id azalan). Hub kartı tür adı (“Filmler” vb.);
  liste detayı “Puanladığım Filmler” vb.
- **R3 — İzlenecekler:** yalnız `status=planned`; tür başına sayaç; liste **yeni eklenen önce**;
  kart başlığı “İzlenecek Filmler/Diziler”, “Okunacak Kitaplar”, “Oynanacak Oyunlar”.
- **R4 — Liste detayı:** başlık+alt başlık; satırlarda kapak/başlık/tür/yıl (ve puanlı listede
  puan); sayfalama; satır mevcut detaya gider. Liste ekranında geri “Listeler”; **kayıt detayında
  geri liste başlığı** (“Puanladığım Filmler” vb.); boş/loading/error.
- **R5 — API:** `GET /v1/lists/overview` `rated`/`planned` sayaçları; `GET /v1/library`
  `rated=true` puanlı, `rated=false` puansız; ikisi de yoksa filtre yok; sayfalama/total; auth.
  `rated=false&sort=rating` puan null olduğu için added tie-breaker’ına düşer; UI bu kombinasyonu
  kullanmaz.
- **R6 — Tutarlılık:** liste detayı canlı kütüphaneyi yansıtır; detayda puan/durum değişince
  geri dönüşte liste yeniden yüklenir; 0005/0006 akışları bozulmaz.
- **R7 — UI:** 06 hub kartları, 04 liste; üç sekme; “+ Yeni liste”/“Özel Listelerim” yok;
  VoiceOver etiketleri, Dynamic Type, klavye gerekmez; kaynak etiketi yok.
- **R8 — Test:** overview sayaçları (rated/planned/type); rated filtre/sıralama/sayfalama;
  auth; iOS client/VM; simülatör hub→liste→detay→geri.
- **R9 — Hata:** 401 auth; 400 geçersiz `rated`/sayfalama; boş liste 200 `items:[]`; Türkçe.
- **R10 — Kapsam:** custom/En İyiler yok; 0008 sınırı korunur.

## Acceptance criteria (8–10)
- [x] AC-1 — Listeler sekmesi dört tür için Puanladıklarım/İzlenecekler sayaçlarını gösterir.
- [x] AC-2 — Puanladıklarım listesi yalnız puanlı kayıtları puan azalan sırada getirir.
- [x] AC-3 — İzlenecekler listesi yalnız planned kayıtları yeni önce getirir.
- [x] AC-4 — Liste detayı sayfalama, satır→detay, geri ve boş/loading/error davranışını sağlar; kayıt detayı geri başlığı gerçek liste adıdır.
- [x] AC-5 — Overview/rated API auth, filtre, total ve hata sözleşmesi doğru.
- [x] AC-6 — 0004/0005/0006 kütüphane, detay, puan, artı/eksi regresyonsuz.
- [x] AC-7 — 06/04 UI, üç sekme, özel liste/+Yeni yok, kaynak etiketi yok.
- [x] AC-8 — Backend sayaç/filtre testleri, iOS client/VM testleri, simülatör akışı.
- [x] AC-9 — VoiceOver/AX5/Dynamic Type kod düzeyinde (puanlı satır dahil); telefon turu **B-11**’de.
- [x] AC-10 — `scripts/check` yeşil; review/QA; docs/ADR; 0008 sınırı.

## Decisions / assumptions
- **D1 “Puanladıklarım” = score dolu**; yalnız yorum/artı-eksi olan kayıt bu listeye girmez.
- **D2 Otomatik listeler kalıcı değil:** her açılışta kütüphane filtresinden üretilir; yeni tablo yok.
- **D3 Modül:** Listeler overview’i `lists` modülü sahiplenir (`library`e bağımlı); filtre `library`
  içinde. Sayaçlar DB projection değil, kişisel ölçekte servis hesabı.
- **D4 Sıra:** Puanladıklarım rating desc/newest; İzlenecekler added desc.
- **D5 Özel listeler:** 06’daki bölüm/buton gösterilmez; tasarımı olmadığı için 0008+.
- **D6 Sekmeler:** üç sekme; En İyiler 0008’de dördüncü sekme olacak.

## Out of scope
- Özel liste oluşturma/üyelik/sıralama, En İyiler, liste kapakları, paylaşım, web.

## Risks
- **Sayaç performansı** → 8 kart, kişisel ölçek; gerekirse sonra projection.
- **rated filtresi** → tüm filtreli kayıt + batch rating map; sayfalama uygulama tarafında.
- **Ölü buton** → 06 custom bölümü bu dilimde hiç render edilmez.
- **Tutarlılık** → detay dönüşünde liste reload.
- **Kapsam sızması** → En İyiler/özel liste testte yok.
