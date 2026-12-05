import ShelfieKit
import SwiftUI

struct LibraryView: View {
  let viewModel: LibraryViewModel
  let onSearch: () -> Void

  @State private var path: [UUID] = []

  var body: some View {
    NavigationStack(path: $path) {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          Text("Kütüphane")
            .font(AuthTheme.title)
            .foregroundStyle(AuthTheme.ink)
            .padding(.top, 18)

          filterChips

          HStack(spacing: 8) {
            Text("\(viewModel.total) kayıt")
              .font(AuthTheme.small)
              .foregroundStyle(AuthTheme.secondary)
            Spacer()
            sortMenu
            statusMenu
          }

          content
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .scrollIndicators(.hidden)
      .background(AuthTheme.background.ignoresSafeArea())
      .refreshable { await viewModel.load() }
      .task { await viewModel.load() }
      .onChange(of: viewModel.typeFilter) { _, _ in
        Task { await viewModel.load() }
      }
      .onChange(of: viewModel.statusFilter) { _, _ in
        Task { await viewModel.load() }
      }
      .onChange(of: viewModel.sort) { _, _ in
        Task { await viewModel.load() }
      }
      .navigationDestination(for: UUID.self) { entryID in
        LibraryDetailView(viewModel: viewModel.makeDetailViewModel(entryID: entryID)) {
          await viewModel.load()
        }
      }
    }
  }

  private var sortMenu: some View {
    Menu {
      ForEach(LibrarySort.allCases, id: \.self) { sort in
        Button(sort.label) { viewModel.sort = sort }
      }
    } label: {
      HStack(spacing: 4) {
        Text(viewModel.sort.label)
        Image(systemName: "arrow.up.arrow.down")
          .font(.caption2)
      }
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(AuthTheme.ink)
      .padding(.horizontal, 10)
      .padding(.vertical, 8)
      .background(AuthTheme.field, in: Capsule())
    }
    .accessibilityLabel("Sıralama")
  }

  private var filterChips: some View {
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

  private var statusMenu: some View {
    Menu {
      Button("Tümü") { viewModel.statusFilter = nil }
      ForEach(LibraryStatus.allCases, id: \.self) { status in
        Button(status.label) { viewModel.statusFilter = status }
      }
    } label: {
      HStack(spacing: 4) {
        Text(viewModel.statusFilter?.label ?? "Tüm durumlar")
        Image(systemName: "chevron.down")
          .font(.caption2)
      }
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(AuthTheme.ink)
      .padding(.horizontal, 12)
      .padding(.vertical, 8)
      .background(AuthTheme.field, in: Capsule())
    }
    .accessibilityLabel("Durum filtresi")
  }

  @ViewBuilder
  private var content: some View {
    if viewModel.isLoading && viewModel.items.isEmpty {
      ProgressView("Kütüphane yükleniyor…")
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
        .tint(AuthTheme.accent)
        .foregroundStyle(AuthTheme.secondary)
    } else if let error = viewModel.error {
      VStack(alignment: .leading, spacing: 12) {
        AuthErrorText(message: error.message)
        Button("Yeniden dene") {
          Task { await viewModel.load() }
        }
        .buttonStyle(.borderedProminent)
      }
      .padding(.top, 20)
    } else if viewModel.items.isEmpty {
      emptyState
    } else {
      LazyVStack(spacing: 10) {
        ForEach(viewModel.items) { item in
          LibraryRow(item: item, onOpen: { path.append(item.id) }) { status in
            Task { await viewModel.updateStatus(item, to: status) }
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
            }
          }
          .buttonStyle(.bordered)
          .tint(AuthTheme.accent)
          .padding(.top, 8)
        }
      }
    }
  }

  private var emptyState: some View {
    VStack(alignment: .leading, spacing: 12) {
      Text(viewModel.typeFilter == nil && viewModel.statusFilter == nil
        ? "Henüz bir şey eklemedin."
        : "Bu filtrelerde kayıt yok.")
        .font(.headline)
        .foregroundStyle(AuthTheme.ink)
      Text("Film, dizi, kitap veya oyun eklemek için Ara sekmesini kullan.")
        .font(AuthTheme.body)
        .foregroundStyle(AuthTheme.secondary)
      Button("Ara") { onSearch() }
        .buttonStyle(.borderedProminent)
        .tint(AuthTheme.accent)
    }
    .padding(.top, 30)
  }
}

struct LibraryRow: View {
  let item: ShelfieKit.LibraryItem
  let onOpen: () -> Void
  let onStatus: (LibraryStatus) -> Void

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

        Spacer(minLength: 4)
        ratingView
      }
      .contentShape(Rectangle())
      .onTapGesture(perform: onOpen)
      .accessibilityElement(children: .combine)
      .accessibilityLabel("\(item.title), \(metadata), \(ratingAccessibility)")
      .accessibilityAddTraits(.isButton)
      .accessibilityHint("Ayrıntıları açar")
      .accessibilityAction { onOpen() }

      statusMenu
    }
    .padding(10)
    .background(AuthTheme.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
  }

  private var statusMenu: some View {
    Menu {
      ForEach(LibraryStatus.allCases, id: \.self) { status in
        Button(status.label) { onStatus(status) }
      }
    } label: {
      HStack(spacing: 4) {
        Text(item.status.label)
        Image(systemName: "chevron.down")
          .font(.caption2)
      }
      .font(.caption.weight(.semibold))
      .foregroundStyle(AuthTheme.ink)
      .padding(.horizontal, 10)
      .padding(.vertical, 6)
      .background(AuthTheme.field, in: Capsule())
      .overlay {
        Capsule().stroke(AuthTheme.border, lineWidth: 1)
      }
    }
    .accessibilityLabel("Durum: \(item.status.label)")
  }

  private var ratingView: some View {
    Group {
      if let rating = item.rating {
        Text(String(format: "%.1f", rating))
          .font(.headline)
          .foregroundStyle(AuthTheme.accent)
      } else {
        Text("—")
          .font(.subheadline)
          .foregroundStyle(AuthTheme.secondary)
      }
    }
    .accessibilityHidden(true)
  }

  private var ratingAccessibility: String {
    item.rating.map { "Puan \(String(format: "%.1f", $0))" } ?? "Puan verilmedi"
  }

  private var metadata: String {
    [item.mediaType.label, item.year.map(String.init), item.creator]
      .compactMap { $0 }
      .joined(separator: " · ")
  }
}

struct CatalogArtwork: View {
  let title: String
  let mediaType: MediaType
  let coverUrl: String?

  var body: some View {
    Group {
      if let coverUrl, let url = URL(string: coverUrl) {
        AsyncImage(url: url) { phase in
          if let image = phase.image {
            image.resizable().scaledToFill()
          } else {
            fallback
          }
        }
      } else {
        fallback
      }
    }
    .frame(width: 64, height: 88)
    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    .accessibilityHidden(true)
  }

  private var fallback: some View {
    ZStack(alignment: .bottomLeading) {
      mediaType.tint
      Text(initials)
        .font(.caption.weight(.bold))
        .foregroundStyle(.white)
        .padding(6)
    }
  }

  private var initials: String {
    let words = title.split(separator: " ").prefix(2)
    let letters = words.compactMap(\.first)
    return letters.isEmpty ? "?" : String(letters).uppercased()
  }
}
