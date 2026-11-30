# ADR 0001 — Java 25 + Spring Boot 4.2 + PostgreSQL 18, iOS SwiftUI istemci

- Status: Accepted
- Date: 2026-11-30

## Context
Shelfie greenfield bir projedir; tek geliştirici yazacak, istemci yalnız iOS olacak ve ürün
kişisel ölçekte kalacak. Sunucu tarafında ilişkisel kurallar (tek puan, liste sırası, cascade
silme) ve gerçek PostgreSQL davranışı kanıtlanmalı. Ekip kararı: JVM + Spring Boot + Maven.

## Decision
Sunucu Java 25 (LTS) üzerinde Spring Boot 4.2.0 ile yazılır ve Maven Wrapper ile derlenir.
Veritabanı PostgreSQL 18'dir (yerelde Docker Compose, testte Testcontainers 2.0.5
`testcontainers-postgresql`); migration Flyway ile yönetilir. Test: JUnit Jupiter 5.14.5
(`junit-bom` ile sabit), Mockito ve Testcontainers; modül sınırları Spring Modulith 2.2.0 ile
doğrulanır; API belgesi springdoc-openapi 3.2 ile üretilir. İstemci iOS 18+ üzerinde Swift 6 ve
SwiftUI + MVVM'dir; v1'de üçüncü taraf iOS bağımlılığı yoktur.

## Consequences
- JVM'in olduğu yerde tip güvenli, test edilebilir ve tek deploy birimli bir sunucu; ekosistem
  olgun, Spring'in transaction/test desteği güçlü.
- Maliyet: JVM bellek/başlangıç yükü, Maven indirme süresi ve JDK 25'in ayrıca kurulması
  (geliştirme makinesinde JDK 26 var; `requires` satırı JDK 25 ister).
- Docker çalışmıyorsa integration testleri kırmızıdır; Docker'sız ortamlarda (GitHub macOS
  runner) integration koşmaz.
- JUnit sürümü kullanıcı kararıyla 5.14.5'te sabitlendi; Spring Boot 4.2 varsayılanı JUnit Jupiter
  6.1.3'tür. `junit-bom` 5.14.5 (Jupiter 5.14 + Platform 1.14) alignment'ı proje POM'unda import
  edilir; Platform ve Jupiter sürümleri asla karıştırılmaz. Spring Boot 4.2'nin test desteği 5.14
  ile çalışmazsa karar noktası walking skeleton'ın BUILD adımıdır: JUnit 6'ya geçiş (ADR revizyonu)
  veya Boot 3.5.16 (JUnit 5, ama OSS desteği 2026-06'da bitti) — ikisi de yeni bir ADR ister.

## Alternatives considered
- **Kotlin + Spring Boot**: aynı platforma ikinci bir dil eklerdi; solo geliştirici için kazanç
  getirmezdi (reddedildi).
- **TypeScript + Fastify + Drizzle**: daha hızlı başlangıç, ama kullanıcı JVM'i seçti; SQL ağırlıklı
  kurallarda Spring'in transaction/test altyapısı daha güçlü (reddedildi).
- **Swift + Vapor**: tek dil cazip, ancak Linux CI/deploy ve ORM ekosistemi zayıf (reddedildi).

## Revisit triggers
- Ekip 2+ geliştiriciye çıkar veya sunucu tarafına ikinci bir dil gerekir.
- Yönetilen platform Java 25'i desteklemez ya da Boot 4.2 bakım penceresi kapanır.
- iOS-only varsayımı değişir (Android/web istemci).
