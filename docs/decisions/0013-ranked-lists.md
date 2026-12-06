# ADR 0013 — En İyiler (10’luk manuel ranked listeler)

- Status: Accepted
- Date: 2026-12-06

## Context
Kullanıcı tür başına en sevdiği 10 kaydı seçip elle sıralamak istiyor (05). Ekleme akışı tasarımda
yok; custom listeler/25/50 ayrı dilim.

## Decision
- Dört tür (movie/tv/book/game) için **tek liste**, sabit kapasite **10**.
- `ranked_list_entries`: user+media+entry+position; user/entry FK cascade, position 0–9,
  unique(user,media,entry/position). `lists` modülü sahiplenir; `library` entry sahipliği/türü.
- Detay “En İyiler’e ekle” aksiyonu üyeliği göstermek için detay yüklenirken bir kez
  `GET /v1/lists/ranked/{mediaType}` çağırır (1 ek istek; sonraki cache/projection 0009+).
- Detayda “En İyiler’e ekle” (`POST`); listede swipe/çıkar (`DELETE`) ve `.onMove` sırası;
  **Bitti** tam sırayı atomik `PUT order` ile kaydeder. Ekleme listede değil, detayda.
- Sıra değişiminde replace-all transaction; aynı kullanıcı için `users FOR UPDATE` kilidi
  read-modify-write’ı serileştirir; kapasite/duplicate DB+servis 409.
- `lists` modülü catalog/library/shared bağımlı; ranked DTO media type + LibraryItem taşır.

## Consequences
- Kalıcı liste tablosu yok; tür başına entry seti implicit.
- Aynı entry farklı tür listesine giremez (media type eşleşmesi).
- Custom listeler/adlandırma, 25/50 ve otomatik top-10 sonraki dilimler.
- Ekleme yalnız detaydan; 10 dolduğunda yeni ekleme 409, önce çıkarma gerekir.

## Alternatives
- Automatik top-10: kullanıcı seçimi kaybolur; reddedildi.
- Listede ekle picker’ı: tasarım boşluğu daha büyük; detay aksiyonu minimal kabul.
- Ranked list tablosu + liste adı: 0008 kapsamı dışı; reddedildi.
