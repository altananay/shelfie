package com.shelfie.library;

import com.shelfie.catalog.CatalogType;
import com.shelfie.catalog.Provider;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class LibraryDtos {

  private LibraryDtos() {}

  public record AddRequest(
      @NotNull Provider provider,
      @NotNull CatalogType mediaType,
      @NotBlank @Size(max = 128) String externalId,
      LibraryStatus status) {}

  public record UpdateStatusRequest(@NotNull LibraryStatus status) {}

  public record SearchItem(
      Provider provider,
      CatalogType mediaType,
      String externalId,
      String title,
      Integer year,
      String creator,
      String coverUrl,
      boolean inLibrary) {}

  public record SearchResponse(List<SearchItem> items, List<String> warnings) {}

  public record LibraryItem(
      UUID id,
      Provider provider,
      CatalogType mediaType,
      String externalId,
      String title,
      Integer year,
      String creator,
      String coverUrl,
      java.math.BigDecimal rating,
      LibraryStatus status,
      Instant addedAt,
      Instant updatedAt) {}

  public record LibraryDetail(
      UUID id,
      Provider provider,
      CatalogType mediaType,
      String externalId,
      String title,
      Integer year,
      String creator,
      String coverUrl,
      java.math.BigDecimal rating,
      String review,
      LibraryStatus status,
      Instant addedAt,
      Instant updatedAt) {}

  public record UpdateDetailRequest(
      @NotNull LibraryStatus status,
      @jakarta.validation.constraints.DecimalMin("0.0")
          @jakarta.validation.constraints.DecimalMax("10.0")
          java.math.BigDecimal rating,
      @Size(max = 2000) String review) {}

  public record LibraryListResponse(List<LibraryItem> items, int offset, int limit, long total) {}
}
