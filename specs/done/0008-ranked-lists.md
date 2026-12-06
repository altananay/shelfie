# Spec 0008 — En İyiler (elle sıralı 10’luk listeler)

- Status: Shipped
- Owner: altananay
- Created: 2026-12-06
- Design: `docs/design/ios/05-en-iyiler-elle-siralama.png`
- Builds on: 0004 kütüphane, 0005 puan, 0006 artı/eksi, 0007 listeler

## Why
Kullanıcı tür başına en sevdiği 10 kaydı **kendi seçip** elle sıralamak istiyor. 05 tasarımı
sıralamayı gösteriyor; ekleme/çıkarma akışı tasarımda yok. Bu dilim minimal bir detay aksiyonu
ekler; özel/custom listeler sonraki dilim.

## Scope
- Dördüncü sekme **En İyiler**; dört tür: Film, Dizi, Kitap, Oyun.
- Tür başına **tek liste**, hedef kapasite **10**, manuel üyelik ve sıra.
- Kayıt detayında **“En İyiler’e ekle”**; listede **çıkar** (swipe) ve **sürükle-sırala**;
  **“Bitti”** sırayı kaydeder.
- V8 `ranked_list_entries`; `lists` modülü; `GET/POST/DELETE/PUT /v1/lists/ranked/...`.
- **Kapsam dışı:** custom listeler/liste adı, 25/50 hedef, 10’dan fazla, paylaşım, otomatik
  top-10, En İyiler dışı listeler, web.

## Requirements
- **R1 — En İyiler ekranı:** dört tür seçici; seçili türün “En Sevdiğim 10 …” başlığı;
  boş/loading/error; rank 1..n; her satırda kapak/başlık/sürükle tutamacı; “Bitti” üstte.
- **R2 — Ekle:** yalnız mevcut kütüphane kaydı; detaydan `POST`; kayıt türü seçili listeyle
  eşleşmeli; kapasite 10; duplicate 409; tam liste 409; başarıda sıra sonuna eklenir.
- **R3 — Çıkar:** `DELETE`; yalnız kendi listesindeki entry; 404/204; kalan kayıtlar sırayı
  boşluksuz korur; UI swipe.
- **R4 — Sırala/Kaydet:** `.onMove` yerel sıra; “Bitti” `PUT order` ile tam listeyi atomik kaydeder;
  eksik/fazla/yanlış entry 400; hata yerel sırayı bozmaz.
- **R5 — Veri:** `ranked_list_entries` user/media/entry/position; entry FK cascade; position 0–9
  unique; aynı user/media/entry tek. `lists` modülü sahiplenir; `library` entry sahipliği/türü.
- **R6 — Sahiplik/auth:** tüm uçlar auth; başka kullanıcının entry/listesi 404; kullanıcı silme
  cascade. Kütüphane/detay/puan/artı-eksi/sort regresyonsuz.
- **R7 — UI:** 05 paleti, dört tür pill, drag handle, Bitti; özel liste/+Yeni yok; kaynak etiketi
  yok; VoiceOver etiketleri (rank, title, sürükle/sil) ve Dynamic Type.
- **R8 — Test:** V8 constraint/unique/cascade; add/remove/order/capacity/duplicate/wrong type/
  ownership/auth; iOS client/VM; simülatör 4 tür + detaydan ekleme/liste; reorder/remove/persist
  telefon B-11 turunda.
- **R9 — Limit/performans:** 10 entry; 1 liste sorgusu + en fazla 10 item lookup (1+N); kişisel ölçek, kabul.
- **R10 — Kapsam:** custom listeler ve 0009 ayrı; no auto top-10.

## Acceptance criteria (8–10)
- [x] AC-1 — En İyiler dört türü ve tür başına boş/liste ekranını gösterir.
- [x] AC-2 — Detaydan ekleme yalnız aynı tür/kütüphane kaydına; capacity/duplicate 409.
- [x] AC-3 — Swipe/çıkar 204/404; kalan sıra boşluksuz.
- [x] AC-4 — Sürükle-sırala + Bitti atomik order; hatalı order 400; hata UI’da.
- [x] AC-5 — V8 unique/cascade/position; migration testi.
- [x] AC-6 — Auth/ownership; başka kullanıcı 404; 0005/0006/0007 regresyonsuz.
- [x] AC-7 — 05 UI, dört pill, Bitti, boş/loading/error, kaynak etiketi yok.
- [x] AC-8 — Backend/iOS testleri; simülatörde detaydan ekleme/liste; sırala→Bitti→çıkar→kalıcı
  telefon B-11 turunda.
- [x] AC-9 — VoiceOver/AX5/Dynamic Type kod düzeyinde; telefon turu B-11.
- [x] AC-10 — `scripts/check`; review/QA; ADR; custom 0009 sınırı.

## Decisions / assumptions
- **D1 Dört tür:** 05’te Dizi yok; tutarlılık için Film/Dizi/Kitap/Oyun dört liste.
- **D2 Manuel:** Otomatik top-10 yok; üyelik detaydan ekleme, çıkarma listede.
- **D3 Ekleme yeri:** Tasarımda ekleme yok; detayda küçük “En İyiler’e ekle” aksiyonu
  (mevcut detayın alt kısmı); listede ekleme butonu yok.
- **D4 Sabit 10:** hedef boyut 10; 25/50 ve liste adı 0009+.
- **D5 Sıra:** position 0..n-1; Bitti’de tam liste PUT; remove sonrası compact.
- **D6 Modül:** `lists` ranked tablosunu/servisi sahiplenir; `library` entry doğrulaması.

## Out of scope
- Custom listeler/adlandırma, 25/50, 10’dan fazla, otomatik top-10, paylaşım, web, liste kapakları.

## Risks
- **Tasarım boşluğu** → detay aksiyonu minimal; listede yalnız çıkar/sırala.
- **Reorder unique position** → replace-all transaction.
- **Kapasite yarışı** → DB unique + 409.
- **Kullanıcı/entry sahipliği** → her uçta library doğrulaması.
- **0007 regresyonu** → mevcut auto list tests + simulator.
