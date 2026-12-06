import ShelfieKit
import SwiftUI

struct ListsView: View {
  let viewModel: ListsViewModel

  @State private var path: [AutoListFilter] = []

  private let columns = [
    GridItem(.flexible(), spacing: 10),
    GridItem(.flexible(), spacing: 10),
  ]

  var body: some View {
    NavigationStack(path: $path) {
      ScrollView {
        VStack(alignment: .leading, spacing: 22) {
          Text("Listeler")
            .font(AuthTheme.title)
            .foregroundStyle(AuthTheme.ink)
            .padding(.top, 18)

          if viewModel.isLoading && viewModel.overview == nil {
            ProgressView("Yükleniyor…")
              .tint(AuthTheme.accent)
              .frame(maxWidth: .infinity)
              .padding(.top, 30)
          } else if let error = viewModel.error, viewModel.overview == nil {
            AuthErrorText(message: error.message)
            Button("Yeniden dene") {
              Task { await viewModel.load() }
            }
            .buttonStyle(.borderedProminent)
            .tint(AuthTheme.accent)
          } else {
            if totalCount == 0 {
              Text("Henüz puanladığın veya izlenecek bir kaydın yok.")
                .font(AuthTheme.small)
                .foregroundStyle(AuthTheme.secondary)
                .padding(.vertical, 8)
            }
            section(
              title: "PUANLADIKLARIM",
              kind: .rated,
              cardStyle: .rated)
            section(
              title: "İZLENECEKLER",
              kind: .planned,
              cardStyle: .planned)
          }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 24)
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .scrollIndicators(.hidden)
      .background(AuthTheme.background.ignoresSafeArea())
      .onAppear { Task { await viewModel.load() } }
      .navigationDestination(for: AutoListFilter.self) { filter in
        AutoListDetailView(viewModel: viewModel.makeListViewModel(filter)) {
          await viewModel.load()
        }
      }
      .toolbar(.hidden, for: .navigationBar)
    }
  }

  private var totalCount: Int {
    guard let overview = viewModel.overview else { return 0 }
    return (overview.rated + overview.planned).reduce(0) { $0 + $1.count }
  }

  private enum CardStyle {
    case rated
    case planned
  }

  private func section(title: String, kind: AutoListKind, cardStyle: CardStyle) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      Text(title)
        .font(.caption.weight(.semibold))
        .foregroundStyle(AuthTheme.secondary)
      LazyVGrid(columns: columns, spacing: 10) {
        ForEach(MediaType.allCases, id: \.self) { mediaType in
          let filter = AutoListFilter(kind: kind, mediaType: mediaType)
          NavigationLink(value: filter) {
            card(
              filter: filter,
              count: viewModel.count(for: kind, mediaType: mediaType),
              style: cardStyle)
          }
          .buttonStyle(.plain)
        }
      }
    }
  }

  private func card(filter: AutoListFilter, count: Int, style: CardStyle) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      if style == .rated {
        Text(filter.cardTitle)
          .font(.headline)
          .foregroundStyle(.white)
        Spacer(minLength: 22)
        Text("\(count) \(filter.mediaType.label.lowercased())")
          .font(.caption)
          .foregroundStyle(.white.opacity(0.85))
      } else {
        HStack(spacing: 7) {
          Circle()
            .fill(filter.mediaType.tint)
            .frame(width: 7, height: 7)
          Text(filter.cardTitle)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AuthTheme.ink)
            .lineLimit(2)
        }
        Spacer(minLength: 18)
        Text("\(count) \(filter.mediaType.label.lowercased())")
          .font(.caption)
          .foregroundStyle(AuthTheme.secondary)
      }
    }
    .padding(14)
    .frame(maxWidth: .infinity, minHeight: 104, alignment: .leading)
    .background(
      style == .rated ? filter.mediaType.tint : AuthTheme.field,
      in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    .overlay {
      if style == .planned {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
          .stroke(AuthTheme.border, lineWidth: 1)
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel("\(filter.detailTitle), \(count) kayıt")
  }
}
