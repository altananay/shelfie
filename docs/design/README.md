# Tasarım referansları

Shelfie istemci tasarımları. Spec'lerin "Design reference" alanı bu dosyaları gösterir; tasarım
spec içine kopyalanmaz (`docs/testing.md`, Evidence policy).

## Klasör düzeni

```
docs/design/
├── README.md      # bu indeks, akış ve yol haritası
├── ios/           # iOS ekranları
└── web/           # web (planlanan istemci) ekranları
```

> **Eski yollar:** Shipped spec 0001/0002 içindeki `docs/design/01-kutuphane.png` gibi yollar
> tarihseldir; güncel dosya `docs/design/ios/01-kutuphane.png`'tir. Shipped spec'ler immutable.

## iOS

| Dosya | Ekran | Not |
|---|---|---|
| `ios/01-kutuphane.png` | Kütüphane | Tüm/Film/Dizi/Kitap/Oyun süzgeci, puana göre sıralama, durum etiketleri |
| `ios/02-ara-ve-ekle.png` | Ara / Ekle | TMDB, Open Library ve RAWG sonuçları; "Ekle" düğmesi |
| `ios/03-detay-ve-puanlama.png` | Detay ve puanlama | Durum çipleri, 0–10 puan kaydırıcısı, yorum, "Kaydet" |
| `ios/04-izlenecek-diziler.png` | Liste detayı | "İzlenecek Diziler" (Planlandı) listesi |
| `ios/05-en-iyiler-elle-siralama.png` | En İyiler | Elle sürükle-sırala; 10'luk ranked listeler |
| `ios/06-listeler.png` | Listeler | Puanladıklarım · İzlenecekler · Özel listelerim |
| `ios/07-detay-arti-eksi.png` | Detay — artı/eksiler | Puan + "Artılar"/"Eksiler" listeleri; satır ekle/sil |
| `ios/08-uye-ol.png` | Üye ol / ilk kurulum | E-posta, kullanıcı adı, parola; tek yerel hesap |
| `ios/09-giris.png` | Giriş | E-posta veya kullanıcı adı + parola; Face ID seçeneği |
| `ios/10-sifremi-unuttum.png` | Şifremi unuttum | Kurtarma e-postası isteme ekranı (tasarım) |
| `ios/11-eposta-gonderildi.png` | E-posta gönderildi | Bilgi/onay ekranı (tasarım) |
| `ios/12-yeni-sifre.png` | Yeni şifre | Token/bağlantı sonrası parola belirleme (tasarım) |

## Web (planlanan istemci)

Web kapsamı bootstrap'ta yok; ayrı spec ile açılır (yol haritası: web foundation).
Tasarımlar referanstır, uygulama sırası spec'te yazılır.

| Dosya | Ekran | Not |
|---|---|---|
| `web/w1-kutuphane.png` | Kütüphane | Sol menü, kart ızgarası, puan rozetleri, "Ekle" |
| `web/w2-detay-arti-eksi.png` | Detay | Sol: durum/puan/yorum; sağ: artı/eksi listeleri ve ekleme alanları |
| `web/w3-en-iyiler-siralama.png` | En İyiler | Sürükle-sırala listesi, "Elle sıralama" paneli |
| `web/w4-uye-ol.png` | Üye ol | Kayıt formu (tasarım) |
| `web/w5-giris.png` | Giriş | E-posta/kullanıcı adı + parola (tasarım) |
| `web/w6-sifremi-unuttum.png` | Şifremi unuttum | Kurtarma e-postası isteme (tasarım) |
| `web/w7-eposta-gonderildi.png` | E-posta gönderildi | Bilgi/onay ekranı (tasarım) |
| `web/w8-yeni-sifre.png` | Yeni şifre | Token/bağlantı sonrası parola belirleme (tasarım) |

## Auth akışı ve kapsam

- **iOS:** `08-uye-ol` → `09-giris`; girişte `10-sifremi-unuttum` →
  `11-eposta-gonderildi` → `12-yeni-sifre`. Face ID akışı `09-giris` ve oturum açık kabukta
  hesap menüsündedir.
- **Web:** `w4-uye-ol` → `w5-giris` → `w6-sifremi-unuttum` → `w7-eposta-gonderildi` →
  `w8-yeni-sifre`.
- **Önemli:** Bu ekranlar **tasarım referansıdır**; şifre sıfırlama backend akışı v1'de yok
  (**B-8**). Tasarım, "E-posta adresini yaz, sana şifre sıfırlama bağlantısı gönderelim" akışını
  varsayıyor; yerel backend'de **SMTP/e-posta gönderimi yok**. Uygulamadan önce B-8 spec'inde
  e-posta altyapısı veya yerel kurtarma kodu kararı verilmeli; tasarım buna göre revize edilebilir.
  Web istemcisi de henüz yok; web auth uygulaması web foundation spec'ine bağlıdır.
- Tasarım dosyaları koda dönüşmeden önce yeni spec/plan açılır (invariant 1: no spec, no code).

## Yol haritası (plan)

1. **Auth design pass — B-12** (sıradaki): mevcut iOS auth UI'sini `ios/08-12` tasarımlarına
   yaklaştır; hesap çubuğunu üst safe-area'ya al (**B-10**), VoiceOver/Dynamic Type denetimi
   (**B-11**). Şifre sıfırlama ekranları bu geçişte yalnız görsel/akış tasarımı olarak kalır;
   backend olmadan "çalışan" akış gösterilmez. Web auth, web foundation'dan sonra.
2. **Password reset — B-8**: ayrı spec. Token üretimi/expiry/single-use, kullanıcı numaralandırmama,
   hız sınırı ve e-posta/yerel kurtarma stratejisi kararlaştırılır; tasarım `ios/10–12` ve
   `web/w6-w8` hazırdır.
3. **Web foundation** ve katalog/kütüphane özellikleri: ilgili spec'lerle.

## Dosya adlandırma

- iOS: `NN-ad-ad.png` — iki haneli sıra, ASCII, küçük harf, boşluksuz (ör. `10-sifremi-unuttum.png`).
- Web: `wN-ad-ad.png` — `w` + sıra, ASCII, küçük harf, boşluksuz (ör. `w6-sifremi-unuttum.png`).
- `@2x`, `·`, Türkçe karakter ve boşluk kullanılmaz; ekran sırası klasör içinde dosya adıyla taşınır.

## Tasarım dili

Sıcak krem zemin, turuncu vurgu, tür renkleri (film lacivert, dizi mor, kitap kahve, oyun yeşil).
Afiş yerine baş harfli renkli bloklar. Bu dosyalar görsel referanstır; davranış ve durumlar
spec'te yazılır.
