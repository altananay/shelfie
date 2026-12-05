import ShelfieKit
import SwiftUI

struct AutoListDetailView: View {
  let viewModel: AutoListViewModel
  let onChanged: @MainActor () async -> Void

  @Environment(\.dismiss) private var dismiss

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Button {
          dismiss()
        } label: {
          HStack(spacing: 4) {
            Image(systemName: "chevron.left")
            Text("Listeler")
          }
          .font(.subheadline.weight(.semibold))
        }
        .buttonStyle(.plain)
        .foregroundStyle(AuthTheme.accent)
        .padding(.top, 8)
        .accessibilityIdentifier("auto-list-back")

        VStack(alignment: .leading, spacing: 4) {
          Text(viewModel.filter.detailTitle)
            .font(AuthTheme.title)
            .foregroundStyle(AuthTheme.ink)
          Text(viewModel.filter.subtitle)
            .font(AuthTheme.small)
            .foregroundStyle(AuthTheme.secondary)
        }

        content
      }
      .padding(.horizontal, 20)
      .padding(.bottom, 24)
    }
    .scrollIndicators(.hidden)
    .background(AuthTheme.background.ignoresSafeArea())
    .refreshable { await viewModel.load() }
    .task { await viewModel.load() }
    .navigationBarBackButtonHidden(true)
    .toolbar(.hidden, for: .navigationBar)
  }

  @ViewBuilder
  private var content: some View {
    if viewModel.isLoading && viewModel.items.isEmpty {
      ProgressView("Yükleniyor…")
        .tint(AuthTheme.accent)
        .frame(maxWidth: .infinity)
        .padding(.top, 24)
    } else if let error = viewModel.error, viewModel.items.isEmpty {
      AuthErrorText(message: error.message)
      Button("Yeniden dene") {
        Task { await viewModel.load() }
      }
      .buttonStyle(.borderedProminent)
      .tint(AuthTheme.accent)
    } else if viewModel.items.isEmpty {
      Text("Bu listede henüz kayıt yok.")
        .font(AuthTheme.small)
        .foregroundStyle(AuthTheme.secondary)
        .padding(.top, 20)
    } else {
      LazyVStack(spacing: 10) {
        ForEach(viewModel.items) { item in
          NavigationLink {
            LibraryDetailView(
              viewModel: viewModel.makeDetailViewModel(entryID: item.id),
              backTitle: viewModel.filter.detailTitle
            ) {
              await viewModel.load()
              await onChanged()
            }
          } label: {
            row(item)
          }
          .buttonStyle(.plain)
        }
      }

      if viewModel.hasMore {
        Button {
          Task { await viewModel.loadMore() }
        } label: {
          if viewModel.isLoading {
            ProgressView().tint(AuthTheme.accent)
          } else {
            Text("Daha fazla")
              .font(.subheadline.weight(.semibold))
          }
        }
        .foregroundStyle(AuthTheme.accent)
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
        .disabled(viewModel.isLoading)
      }

      if let error = viewModel.error {
        AuthErrorText(message: error.message)
      }
    }
  }

  private func row(_ item: ShelfieKit.LibraryItem) -> some View {
    HStack(alignment: .top, spacing: 12) {
      CatalogArtwork(title: item.title, mediaType: item.mediaType, coverUrl: item.coverUrl)
      VStack(alignment: .leading, spacing: 4) {
        Text(item.title)
          .font(.headline)
          .foregroundStyle(AuthTheme.ink)
          .lineLimit(2)
        Text(metadata(item))
          .font(AuthTheme.small)
          .foregroundStyle(AuthTheme.secondary)
          .lineLimit(2)
      }
      Spacer(minLength: 4)
      if viewModel.filter.kind == .rated, let rating = item.rating {
        Text(String(format: "%.1f", rating))
          .font(.headline)
          .foregroundStyle(AuthTheme.accent)
      }
    }
    .padding(10)
    .background(AuthTheme.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    .accessibilityElement(children: .combine)
    .accessibilityLabel(accessibilityLabel(item))
    .accessibilityAddTraits(.isButton)
  }

  private func metadata(_ item: ShelfieKit.LibraryItem) -> String {
    [item.mediaType.label, item.year.map(String.init)]
      .compactMap { $0 }
      .joined(separator: " · ")
  }

  private func accessibilityLabel(_ item: ShelfieKit.LibraryItem) -> String {
    var parts = [item.title, metadata(item)]
    if viewModel.filter.kind == .rated, let rating = item.rating {
      parts.append("Puan \(String(format: "%.1f", rating))")
    }
    return parts.joined(separator: ", ")
  }
}
