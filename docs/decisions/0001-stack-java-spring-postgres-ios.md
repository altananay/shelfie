# ADR 0001 — Java 26 + Spring Boot 4.2 + PostgreSQL 18, iOS SwiftUI istemci

- Status: Accepted
- Date: 2026-11-30

## Context
Shelfie greenfield bir projedir; tek geliştirici yazacak, istemci yalnız iOS olacak ve ürün
kişisel ölçekte kalacak. Sunucu tarafında ilişkisel kurallar (tek puan, liste sırası, cascade
silme) ve gerçek PostgreSQL davranışı kanıtlanmalı. Ekip kararı: JVM + Spring Boot + Maven.

## Decision
Sunucu Java 26 üzerinde Spring Boot 4.2.0 ile yazılır ve Maven Wrapper ile derlenir; Spring
Boot 4.2 resmî olarak Java 17–27 aralığını destekler.
Veritabanı PostgreSQL 18'dir (yerelde Docker Compose, testte Testcontainers 2.0.5
`testcontainers-postgresql`); migration Flyway ile yönetilir. Test: JUnit Jupiter
6.1.3 (Spring Boot 4.2 BOM'undan), Mockito ve Testcontainers; modül sınırları Spring Modulith 2.2.0 ile
doğrulanır; API belgesi springdoc-openapi 3.2 ile üretilir. İstemci iOS 18+ üzerinde Swift 6 ve
SwiftUI + MVVM'dir; v1'de üçüncü taraf iOS bağımlılığı yoktur.

## Consequences
- JVM'in olduğu yerde tip güvenli, test edilebilir ve tek deploy birimli bir sunucu; ekosistem
  olgun, Spring'in transaction/test desteği güçlü.
- Maliyet: JVM bellek/başlangıç yükü ve Maven indirme süresi; JDK 26 makinede kurulu olduğu
  için ek kurulum gerekmez. JDK 26 LTS değildir (LTS hattı 25'tir) ve destek penceresi
  kısadır; üretim öncesi LTS'e geçiş değerlendirilmelidir.
- Docker çalışmıyorsa integration testleri kırmızıdır; Docker'sız ortamlarda (GitHub macOS
  runner) integration koşmaz.
- Test framework'ü JUnit Jupiter 6.1.3'tür; Spring Boot 4.2 BOM'u yönetir, `junit-bom` override'ı
  yoktur. Kullanıcının ilk talebi "JUnit 5" idi; JUnit 6 aynı `org.junit.jupiter` API'sinin bir
  sonraki major sürümüdür ve Boot 4.2 + Spring Framework 7.1 ile birlikte test edilmiştir. 5.14
  pinlemek, Platform 1.14'ü Spring'in derlendiği Platform 6.1 ile karıştırma riski taşırdı.

## Alternatives considered
- **Kotlin + Spring Boot**: aynı platforma ikinci bir dil eklerdi; solo geliştirici için kazanç
  getirmezdi (reddedildi).
- **TypeScript + Fastify + Drizzle**: daha hızlı başlangıç, ama kullanıcı JVM'i seçti; SQL ağırlıklı
  kurallarda Spring'in transaction/test altyapısı daha güçlü (reddedildi).
- **Swift + Vapor**: tek dil cazip, ancak Linux CI/deploy ve ORM ekosistemi zayıf (reddedildi).
- **Java 25 (LTS)**: uzun destek penceresi; ama makinede kurulu değil ve kullanıcı mevcut JDK 26'yı
  seçti (reddedildi).
- **JUnit 5.14.5 pinlemek**: ilk talebe birebir uyardı; ama Boot 4.2'nin yönettiği Platform 6.1 ile
  karışma riski ve kalıcı override bakımı nedeniyle reddedildi.

## Revisit triggers
- Ekip 2+ geliştiriciye çıkar veya sunucu tarafına ikinci bir dil gerekir.
- Java 26 desteği sona erer, yönetilen platform Java 26'yı desteklemez ya da üretim için LTS
  zorunlu olur (o zaman 25 veya bir sonraki LTS).
- iOS-only varsayımı değişir (Android/web istemci).
