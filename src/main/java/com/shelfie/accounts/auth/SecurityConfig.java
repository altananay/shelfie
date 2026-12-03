package com.shelfie.accounts.auth;

import java.nio.charset.StandardCharsets;
import java.time.Clock;
import javax.crypto.SecretKey;
import javax.crypto.spec.SecretKeySpec;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.argon2.Argon2PasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.NimbusJwtDecoder;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.security.web.SecurityFilterChain;
import tools.jackson.databind.ObjectMapper;

@Configuration
@EnableWebSecurity
@EnableConfigurationProperties(AuthProperties.class)
public class SecurityConfig {

  private static final int MIN_SECRET_BYTES = 32;

  @Bean
  SecretKey jwtSecretKey(AuthProperties properties) {
    String secret = properties.jwtSecret();
    if (secret == null || secret.getBytes(StandardCharsets.UTF_8).length < MIN_SECRET_BYTES) {
      throw new IllegalStateException(
          "shelfie.auth.jwt-secret must be at least " + MIN_SECRET_BYTES + " bytes (JWT_SECRET)");
    }
    return new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256");
  }

  @Bean
  JwtEncoder jwtEncoder(SecretKey secretKey) {
    return NimbusJwtEncoder.withSecretKey(secretKey).build();
  }

  @Bean
  JwtDecoder jwtDecoder(SecretKey secretKey) {
    return NimbusJwtDecoder.withSecretKey(secretKey).macAlgorithm(MacAlgorithm.HS256).build();
  }

  @Bean
  PasswordEncoder passwordEncoder() {
    // salt 16, hash 32, parallelism 1, memory 64 MiB, iterations 3
    return new Argon2PasswordEncoder(16, 32, 1, 65536, 3);
  }

  @Bean
  Clock clock() {
    return Clock.systemUTC();
  }

  @Bean
  SecurityFilterChain securityFilterChain(
      HttpSecurity http, JwtDecoder jwtDecoder, ObjectMapper objectMapper) throws Exception {
    http.csrf(AbstractHttpConfigurer::disable)
        .sessionManagement(
            session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .authorizeHttpRequests(authorization ->
            authorization
                .requestMatchers(HttpMethod.GET, "/v1/health")
                .permitAll()
                .requestMatchers(HttpMethod.GET, "/v1/auth/status")
                .permitAll()
                .requestMatchers(
                    HttpMethod.POST, "/v1/auth/setup", "/v1/auth/login", "/v1/auth/refresh")
                .permitAll()
                .anyRequest()
                .authenticated())
        .oauth2ResourceServer(oauth2 ->
            oauth2
                .jwt(Customizer.withDefaults())
                .authenticationEntryPoint(new ProblemAuthenticationEntryPoint(objectMapper)))
        .exceptionHandling(exceptions ->
            exceptions
                .authenticationEntryPoint(new ProblemAuthenticationEntryPoint(objectMapper))
                .accessDeniedHandler(new ProblemAccessDeniedHandler(objectMapper)));
    return http.build();
  }
}
