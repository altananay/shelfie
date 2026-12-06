# Domain

Shelfie, tek bir kişinin filmleri, dizileri, kitapları ve oyunları puanladığı, yorumladığı,
kendi sırasına dizdiği ve listelediği kişisel bir katalogdur. Veri kullanıcıya özeldir; sosyal
özellik yoktur. İstemci iOS'tur; doğruluk kaynağı sunucu ve PostgreSQL'dir.

## Glossary
| Term | Meaning |
|---|---|
| Eser (item) | Film, dizi, kitap veya oyun. |
| Media type | `film` · `series` · `book` · `game`. Şemada dört değer; ekran etiketleri iOS'ta türe göre çevrilir. |
| Catalog entry | Dış sağlayıcıdaki eserin bizdeki kimliği: (`provider`, `media_type`, `external_id`) + metadata snapshot'ı. |
| Library entry | Kullanıcının kütüphanesindeki eser: catalog entry + durum + puan + yorum. |
| Durum (status) | `planned` · `in_progress` · `completed` · `dropped`. |
| Puan (rating) | 0–10 arası, 0,5 adımlı değer; veritabanında `numeric(3,1)`; library entry başına tek. |
| Yorum (review) | Opsiyonel düz metin; puanla veya tek başına. |
| Artı/eksi | Detaya bağlı kısa (≤200) pro/con maddeleri; anında eklenir/silinir. |
| Otomatik liste | Kalıcı olmayan görünüm: puanladıklarım (score dolu) veya izlenecekler (planned), türe göre. |
| Ranked list | "En İyiler" listesi: tek tür, 0008’de sabit 10 kayıt, elle sıralı. |
| Collection | "Özel liste": tür serbest, boyut serbest, elle sıralı. |
| Position | Liste içindeki sıra: 0..n-1, liste başına benzersiz. |
| Sağlayıcı (provider) | Metadata kaynağı: TMDB (film/dizi), Open Library (kitap), RAWG (oyun). |
| Yerel hesap | Tek kullanıcı; e-posta ve kullanıcı adı (harf duyarsız tekil) + Argon2id parola. |
| Oturum (session) | Cihaz başına refresh token family'si; access + refresh çifti üretir. |
| Face ID kilidi | Cihazdaki refresh'i `biometryCurrentSet` Keychain ile açan biyometrik kapı; ilk giriş parolalıdır. |

## Rules
- **BR-1** — Bir eser bir kullanıcının kütüphanesine en fazla bir kez girer; katalog kimliği `(provider, media_type, external_id)`, kütüphane tekilliği `(user_id, catalog_id)`dir.
- **BR-2** — Puan 0–10 arasındadır ve 0,5 adımıyla verilir; veritabanında `numeric(3,1)` saklanır. Library entry başına tek puan vardır; yeni değer eskisinin üzerine yazar (last-write-wins).
- **BR-3** — Puan ve yorum opsiyoneldir; ikisi de durumdan bağımsızdır ve birbirini gerektirmez.
- **BR-4** — Durum `planned` · `in_progress` · `completed` · `dropped` değerlerinden biridir; mevcut UI dili Planlandı/Devam ediyor/Bitirdim/Bıraktım. Şema/API değişmez.
- **BR-5** — Kütüphane varsayılan sırası `added_at DESC`, sonra `id`; kullanıcı `sort=rating` seçerse puan azalan, puanı olmayanlar sonda, eşitlikte yeni eklenen önce, sonra id azalan.
- **BR-6** — Ranked list tek media type kabul eder; hedef boyutu 10, 25 veya 50'dir; üyeleri elle sıralanır.
- **BR-7** — Collection türleri karıştırabilir, boyutu serbesttir; üyeleri elle sıralanır.
- **BR-8** — Aynı eser aynı listeye en fazla bir kez girer; farklı listelerde bulunabilir.
- **BR-9** — Kütüphane kaydı silinince o eserin puanı, yorumu, artı/eksi maddeleri ve tüm liste üyelikleri de silinir.
- **BR-10** — Listeye eklenen eser listenin sonuna girer; sıra değişimi komşuları kaydırır, hiçbir üye düşmez.
- **BR-11** — Yorum en fazla 2000 karakter düz metindir; HTML kabul edilmez.
- **BR-19** — Artı/eksi maddeleri puan/yorumdan bağımsızdır; aynı entry+kind+metin tekrar edemez, metin ≤200 ve boş olamaz.
- **BR-12** — Metadata sağlayıcısı başarısız olursa kütüphane kaydı oluşmaz; ekleme atomiktir.
- **BR-13** — Yerel hesap tektir; e-posta ve kullanıcı adı harf duyarsız benzersizdir; giriş her ikisiyle de yapılabilir.
- **BR-14** — Parola Argon2id ile saklanır; düz metin parola DB'de, logda veya yanıtta bulunmaz.
- **BR-15** — Access 15 dakika, refresh 30 gün geçerlidir; her yenilemede refresh döner, eski refresh tekrar kullanılırsa cihazın oturum ailesi iptal edilir.
- **BR-16** — Face ID isteğe bağlıdır: ilk giriş parolayla yapılır, sonraki açılışlarda biyometri saklanan refresh'i açar; çıkış/silme anahtarı siler.
- **BR-17** — Hesap silme kalıcıdır: kullanıcı ve oturumlar silinir; gelecek kullanıcıya bağlı tablolar FK cascade ile aynı silmeye katılır.
- **BR-18** — Bir dakikada 5 hatalı girişten sonra giriş reddedilir; kimlik ve parola loglanmaz.
- **BR-19** — Katalog kaydı sağlayıcı + medya türü + dış kimlikle tekildir; başlık/kapak istemciden değil sağlayıcıdan gelir.
- **BR-20** — Kütüphanede aynı katalog kaydı bir kez bulunur; durum Planlandı, Devam ediyor, Bitirdim veya Bıraktım'dır; ekleme varsayılanı Planlandı'dır.
- **BR-21** — Sağlayıcı arızası kısmi sonuç/uyarı üretir; tümü arızalıysa arama başarısızdır ve yarım kütüphane kaydı oluşmaz.
- **BR-22** — Sağlayıcı anahtarları yalnız sunucuda; arama dışında kullanıcı verisi sağlayıcıya gönderilmez; TMDB/RAWG attribution'ı görünür.

## Sensitive areas
- **Kimlik ve oturum** — yerel parola doğrulaması, Argon2id, access/refresh token, Face ID Keychain anahtarı ve oturum iptali.
- **Kişisel veri** — Hesap silme ve kullanıcı yorumları; başka kullanıcıya sızamaz.
- **Dış sağlayıcı anahtarları** — TMDB/RAWG anahtarları; istemciye asla gitmez.

Bu alanlarda her modda clarify kapısı sorulur, her düzeltme turu yeniden incelenir ve her kriter
kasıtlı bir kırılmayla kırmızı kanıtlanır (`workflows/README.md`, Sensitive areas).

## Out of scope
- Sosyal özellikler: takip, paylaşım, herkese açık yorum/puan, beğeni, moderasyon.
- Web ve Android istemci; yalnız iOS + REST API.
- Öneri motoru, zevk analizi, istatistik ekranları.
- Çevrimdışı düzenleme kuyruğu ve çakışma birleştirme: v1'de yazma çevrimiçidir, okuma önbelleklenir.
- Harici kimlik sağlayıcıları (Sign in with Apple, OAuth), çoklu kullanıcı/açık kayıt, parola sıfırlama ve TLS.
- Goodreads/Letterboxd içe aktarma, barkod tarama, widget, watchOS.
- Yerelleştirme altyapısı: v1 metinleri tasarımdaki Türkçe metinlerdir; çoklu dil sonraki sürüm.
- Kullanıcı verisini dışa aktarma (export); hesap silme vardır.
