import ShelfieKit
import SwiftUI

struct SearchView: View {
  let viewModel: SearchViewModel
  let onAdded: @MainActor () async -> Void

  @FocusState private var searchFocused: Bool

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        Text("Ekle")
          .font(AuthTheme.title)
          .foregroundStyle(AuthTheme.ink)
          .padding(.top, 18)

        searchField
        typeChips

        if viewModel.items.isEmpty && !viewModel.warnings.isEmpty {
          ForEach(viewModel.warnings, id: \.self) { warning in
            Text(warning)
              .font(AuthTheme.small)
              .foregroundStyle(AuthTheme.statusWarning)
          }
        }

        if viewModel.isSearching {
          ProgressView("Aranıyor…")
            .frame(maxWidth: .infinity)
            .padding(.top, 30)
            .tint(AuthTheme.accent)
            .foregroundStyle(AuthTheme.secondary)
        } else if let error = viewModel.error {
          AuthErrorText(message: error.message)
            .padding(.top, 10)
        } else if !viewModel.canSearch {
          Text("Film, dizi, kitap veya oyun ara.")
            .font(AuthTheme.body)
            .foregroundStyle(AuthTheme.secondary)
            .padding(.top, 30)
        } else if viewModel.items.isEmpty {
          Text("Sonuç bulunamadı.")
            .font(AuthTheme.body)
            .foregroundStyle(AuthTheme.secondary)
            .padding(.top, 30)
        } else {
          LazyVStack(spacing: 10) {
            ForEach(viewModel.items) { item in
              SearchRow(
                item: item,
                isAdding: viewModel.addingID == item.id,
                onAdd: { status in
                  searchFocused = false
                  Task {
                    if await viewModel.add(item, status: status) {
                      await onAdded()
                    }
                  }
                })
              }
            }
          }
        }
      .padding(.horizontal, 20)
      .padding(.bottom, 24)
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .scrollIndicators(.hidden)
    .scrollDismissesKeyboard(.interactively)
    .background(AuthTheme.background.ignoresSafeArea())
    .task(id: searchKey) {
      viewModel.clearIfNeeded()
      guard viewModel.canSearch else { return }
      try? await Task.sleep(for: .milliseconds(350))
      guard !Task.isCancelled else { return }
      await viewModel.search()
    }
  }

  private var searchKey: String {
    "\(viewModel.query)|\(viewModel.typeFilter?.rawValue ?? "all")"
  }

  private var searchField: some View {
    HStack(spacing: 10) {
      Image(systemName: "magnifyingglass")
        .foregroundStyle(AuthTheme.secondary)
      TextField(
        "Ara",
        text: Binding(
          get: { viewModel.query },
          set: { viewModel.query = $0 }))
        .focused($searchFocused)
        .textInputAutocapitalization(.never)
        .autocorrectionDisabled()
        .font(AuthTheme.body)
        .foregroundStyle(AuthTheme.ink)
        .accessibilityLabel("Ara")
      if !viewModel.query.isEmpty {
        Button {
          viewModel.query = ""
        } label: {
          Image(systemName: "xmark.circle.fill")
            .foregroundStyle(AuthTheme.secondary)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Aramayı temizle")
      }
    }
    .padding(.horizontal, 16)
    .frame(minHeight: 52)
    .background(AuthTheme.field, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 14, style: .continuous)
        .stroke(AuthTheme.border, lineWidth: 1)
    }
  }

  private var typeChips: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 8) {
        typeChip(nil, "Tümü")
        ForEach(MediaType.allCases, id: \.self) { type in
          typeChip(type, type.label)
        }
      }
    }
  }

  private func typeChip(_ type: MediaType?, _ label: String) -> some View {
    let selected = viewModel.typeFilter == type
    return Button {
      viewModel.typeFilter = type
    } label: {
      Text(label)
        .font(.subheadline.weight(.semibold))
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .foregroundStyle(selected ? .white : AuthTheme.ink)
        .background(selected ? AuthTheme.ink : AuthTheme.field, in: Capsule())
    }
    .buttonStyle(.plain)
    .accessibilityLabel("Tür filtresi: \(label)")
    .accessibilityAddTraits(selected ? .isSelected : [])
  }


}

struct SearchRow: View {
  let item: SearchItem
  let isAdding: Bool
  let onAdd: (LibraryStatus?) -> Void

  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      HStack(alignment: .top, spacing: 12) {
        CatalogArtwork(title: item.title, mediaType: item.mediaType, coverUrl: item.coverUrl)

        VStack(alignment: .leading, spacing: 4) {
          Text(item.title)
            .font(.headline)
            .foregroundStyle(AuthTheme.ink)
            .lineLimit(2)
          Text(metadata)
            .font(AuthTheme.small)
            .foregroundStyle(AuthTheme.secondary)
            .lineLimit(2)
        }

        Spacer(minLength: 0)
      }
      .accessibilityElement(children: .combine)
      .accessibilityLabel("\(item.title), \(metadata)")

      Menu {
        ForEach(LibraryStatus.allCases, id: \.self) { status in
          Button(status.label) { onAdd(status) }
        }
      } label: {
        Group {
          if isAdding {
            ProgressView().tint(.white)
          } else {
            Text(item.inLibrary ? "Eklendi" : "Ekle")
              .font(.subheadline.weight(.bold))
          }
        }
        .frame(minWidth: 76, minHeight: 38)
      } primaryAction: {
        onAdd(nil)
      }
      .menuIndicator(.hidden)
      .buttonStyle(.plain)
      .foregroundStyle(item.inLibrary ? AuthTheme.secondary : .white)
      .background(item.inLibrary ? AuthTheme.divider : AuthTheme.accent, in: Capsule())
      .disabled(item.inLibrary || isAdding)
      .accessibilityLabel(item.inLibrary ? "Kütüphanede" : "Kütüphaneye ekle")
      .accessibilityHint(
        item.inLibrary
          ? "Durumu kütüphaneden değiştir"
          : isAdding ? "Ekleniyor" : "Uzun basarak durum seç")
    }
    .padding(10)
    .background(AuthTheme.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
  }

  private var metadata: String {
    [item.mediaType.label, item.year.map(String.init), item.creator]
      .compactMap { $0 }
      .joined(separator: " · ")
  }
}
