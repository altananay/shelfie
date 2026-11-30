# ADR 0002 — Modüler monolit, beş modül ve Spring Modulith sınırları

- Status: Accepted
- Date: 2026-11-30

## Context
Alan beş ayrı sorumluluk taşır: kimlik/oturum, dış metadata, kullanıcı kütüphanesi, puan/yorum
ve listeler. Tek geliştirici ve tek deploy birimiyle mikroservis maliyeti gereksizdir; ancak
modül sınırlarının yalnız disiplinle korunması, ilk aceleyle catalog'un library'ye sızmasına ve
geri dönüşü pahalı bir çürümeye yol açar.

## Decision
Uygulama modüler bir monolittir: `accounts`, `catalog`, `library`, `ratings`, `lists` ve
`shared`. Her modül kendi web/application/domain/persistence katmanlarını taşır; JPA entity'leri
modül dışına sızmaz, modüller birbirini ID ve application servis arayüzü üzerinden çağırır.
İzinli bağımlılıklar `@ApplicationModule(allowedDependencies = …)` ile bildirilir ve
`ApplicationModules.verify()` testle zorlanır. Modüller arası iletişim senkrondur; event-driven
altyapı v1'de yoktur.

## Consequences
- Sınırlar yoruma değil yapısal teste bağlıdır; yasak kenar CI'da kırmızı olur.
- Tek deploy, tek şema, tek transaction: cascade silme ve tek puan kuralları deterministik kalır.
- Maliyet: modül içi paket düzeni disiplini, Spring Modulith'e ek bağımlılık ve modüller arası
  taşımalarda ek maliyet. Er ya da geç gereken asenkron akışlar v1'de yoktur.
- Modül sınırı yanlış çizilirse düzeltmek refactor ister; bu ADR'nin revisit trigger'ıdır.

## Alternatives considered
- **Tek modül, katmanlı klasörler**: en az tören; ama sınır yalnız disiplinle korunur (reddedildi).
- **Mikroservisler**: dağıtık transaction, ağ hatası ve operasyon yükü solo geliştirici için
  orantısız (reddedildi).
- **Event-driven modüller**: gevşek bağ, ama silme cascade'i ve tek puan kuralı eventual
  consistency'ye dönerdi (v1 için reddedildi).

## Revisit triggers
- Modül sayısı 8'i aşar veya bir modül bağımsız ölçeklenmeyi gerektirir.
- Modül döngüsü kırılamaz hale gelir.
- Ürün sosyal özellik kazanır ve okuma/yazma yükü ayrışır.
