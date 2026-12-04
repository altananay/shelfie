package com.shelfie.catalog;

import java.time.Clock;
import java.time.Instant;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.TimeoutException;
import org.springframework.stereotype.Service;

@Service
public class CatalogService {

  private static final int MAX_LIMIT = 50;
  private static final long SEARCH_DEADLINE_NANOS = java.time.Duration.ofSeconds(4).toNanos();

  private final List<CatalogProvider> providers;
  private final CatalogRepository repository;
  private final Clock clock;

  public CatalogService(
      List<CatalogProvider> providers, CatalogRepository repository, Clock clock) {
    this.providers = providers;
    this.repository = repository;
    this.clock = clock;
  }

  public CatalogSearchResult search(String query, CatalogType type, int limit) {
    String normalized = query == null ? "" : query.trim();
    if (normalized.length() < 2 || normalized.length() > 100) {
      throw new CatalogValidationException("Arama en az 2, en fazla 100 karakter olmalı.");
    }
    int effectiveLimit = Math.max(1, Math.min(limit, MAX_LIMIT));

    List<ProviderCall> calls = new ArrayList<>();
    for (CatalogProvider provider : providers) {
      if (type == null) {
        for (CatalogType supported : provider.supportedTypes()) {
          calls.add(new ProviderCall(provider, supported));
        }
      } else if (provider.supportedTypes().contains(type)) {
        calls.add(new ProviderCall(provider, type));
      }
    }
    if (calls.isEmpty()) {
      throw new CatalogValidationException("Bu tür için arama sağlayıcısı yok.");
    }

    List<List<CatalogItem>> successful = new ArrayList<>();
    List<String> warnings = new ArrayList<>();
    int successes = 0;
    long deadline = System.nanoTime() + SEARCH_DEADLINE_NANOS;
    ExecutorService executor = Executors.newVirtualThreadPerTaskExecutor();
    try {
      List<Future<CallOutcome>> futures = new ArrayList<>();
      for (ProviderCall call : calls) {
        futures.add(
            executor.submit(() -> {
              try {
                return new CallOutcome(
                    true, call.provider().search(normalized, call.type(), effectiveLimit), null);
              } catch (ProviderException exception) {
                return new CallOutcome(
                    false,
                    List.of(),
                    call.provider().provider().displayName() + ": " + exception.getMessage());
              }
            }));
      }
      for (Future<CallOutcome> future : futures) {
        try {
          long remaining = Math.max(0, deadline - System.nanoTime());
          CallOutcome outcome = future.get(remaining, TimeUnit.NANOSECONDS);
          if (outcome.success()) {
            successes++;
            successful.add(outcome.items());
          } else {
            warnings.add(outcome.warning());
          }
        } catch (InterruptedException exception) {
          Thread.currentThread().interrupt();
          warnings.add("Arama kesildi.");
        } catch (ExecutionException | TimeoutException exception) {
          future.cancel(true);
          warnings.add("Sağlayıcı yanıt vermedi.");
        }
      }
    } finally {
      executor.shutdownNow();
    }

    if (successes == 0) {
      throw new ProviderUnavailableException("Katalog sağlayıcılarına ulaşılamıyor.");
    }

    List<CatalogItem> merged = new ArrayList<>();
    Set<String> seen = new HashSet<>();
    for (int index = 0; index < effectiveLimit; index++) {
      for (List<CatalogItem> items : successful) {
        if (index >= items.size()) {
          continue;
        }
        CatalogItem item = items.get(index);
        String key =
            item.provider().value() + "|" + item.mediaType().value() + "|" + item.externalId();
        if (seen.add(key)) {
          merged.add(item);
        }
        if (merged.size() >= effectiveLimit) {
          break;
        }
      }
      if (merged.size() >= effectiveLimit) {
        break;
      }
    }
    return new CatalogSearchResult(List.copyOf(merged), warnings.stream().distinct().toList());
  }

  /**
   * Resolves the provider details outside any database transaction. The caller then commits the
   * short catalog write together with its own write inside a transaction.
   */
  public CatalogDraft prepare(Provider provider, CatalogType mediaType, String externalId) {
    if (externalId == null || externalId.isBlank() || externalId.length() > 128) {
      throw new CatalogValidationException("Geçersiz katalog kimliği.");
    }
    CatalogProvider catalogProvider =
        providers.stream()
            .filter(candidate -> candidate.provider() == provider)
            .findFirst()
            .orElseThrow(() -> new CatalogValidationException("Sağlayıcı desteklenmiyor."));
    if (!catalogProvider.supportedTypes().contains(mediaType)) {
      throw new CatalogValidationException("Sağlayıcı bu türü desteklemiyor.");
    }
    java.util.Optional<CatalogEntry> cached = repository.find(provider, mediaType, externalId);
    if (cached.isPresent()) {
      return new CatalogDraft(cached.get(), null);
    }
    ProviderDetails details = catalogProvider.details(mediaType, externalId);
    return new CatalogDraft(null, details);
  }

  /** Short database-only commit; call inside the caller's transaction. */
  public CatalogEntry commit(CatalogDraft draft) {
    if (draft.cached() != null) {
      return draft.cached();
    }
    return repository.upsert(
        draft.details().item(), draft.details().metadataJson(), Instant.now(clock));
  }

  public CatalogEntry resolve(Provider provider, CatalogType mediaType, String externalId) {
    return commit(prepare(provider, mediaType, externalId));
  }

  private record ProviderCall(CatalogProvider provider, CatalogType type) {}

  private record CallOutcome(boolean success, List<CatalogItem> items, String warning) {}
}
