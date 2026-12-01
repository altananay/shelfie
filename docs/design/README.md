# Tasarım referansları

Shelfie istemci tasarımları. Spec'lerin "Design reference" alanı bu dosyaları gösterir; tasarım
spec içine kopyalanmaz (`docs/testing.md`, Evidence policy).

## iOS

| Dosya | Ekran | Not |
|---|---|---|
| `01-kutuphane.png` | Kütüphane | Tüm/Film/Dizi/Kitap/Oyun süzgeci, puana göre sıralama, durum etiketleri |
| `02-ara-ve-ekle.png` | Ara / Ekle | TMDB, Open Library ve RAWG sonuçları; "Ekle" düğmesi |
| `03-detay-ve-puanlama.png` | Detay ve puanlama | Durum çipleri, 0–10 puan kaydırıcısı, yorum, "Kaydet" |
| `04-izlenecek-diziler.png` | Liste detayı | "İzlenecek Diziler" (Planlandı) listesi |
| `05-en-iyiler-elle-siralama.png` | En İyiler | Elle sürükle-sırala; 10'luk ranked listeler |
| `06-listeler.png` | Listeler | Puanladıklarım · İzlenecekler · Özel listelerim |
| `07-detay-arti-eksi.png` | Detay — artı/eksiler | Puan + "Artılar"/"Eksiler" listeleri; satır ekle/sil |

## Web (planlanan istemci)

Web kapsamı bootstrap'ta yok; ayrı spec ile açılır (yol haritası: web foundation).
Tasarımlar referanstır, uygulama sırası spec'te yazılır.

| Dosya | Ekran | Not |
|---|---|---|
| `web/w1-kutuphane.png` | Kütüphane | Sol menü, kart ızgarası, puan rozetleri, "Ekle" |
| `web/w2-detay-arti-eksi.png` | Detay | Sol: durum/puan/yorum; sağ: artı/eksi listeleri ve ekleme alanları |
| `web/w3-en-iyiler-siralama.png` | En İyiler | Sürükle-sırala listesi, "Elle sıralama" paneli |

Tasarım dili: sıcak krem zemin, turuncu vurgu, tür renkleri (film lacivert, dizi mor, kitap
kahve, oyun yeşil). Afiş yerine baş harfli renkli bloklar. Bu dosyalar görsel referanstır;
davranış ve durumlar spec'te yazılır.
