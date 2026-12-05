import ShelfieKit

enum AutoListKind: String, Hashable, Sendable {
  case rated
  case planned
}

struct AutoListFilter: Hashable, Identifiable, Sendable {
  let kind: AutoListKind
  let mediaType: MediaType

  var id: String { "\(kind.rawValue)-\(mediaType.rawValue)" }

  var status: LibraryStatus? {
    kind == .planned ? .planned : nil
  }

  var ratedFilter: Bool? {
    kind == .rated ? true : nil
  }

  var sort: LibrarySort {
    kind == .rated ? .rating : .added
  }

  var cardTitle: String {
    kind == .rated ? mediaType.pluralLabel : plannedTitle
  }

  var detailTitle: String {
    kind == .rated ? "Puanladığım \(mediaType.pluralLabel)" : plannedTitle
  }

  var subtitle: String {
    switch (kind, mediaType) {
    case (.rated, _): "Puan verdiklerin"
    case (.planned, .book): "Henüz okumadıkların"
    case (.planned, .game): "Henüz oynamadıkların"
    case (.planned, _): "Henüz izlemediklerin"
    }
  }

  private var plannedTitle: String {
    switch mediaType {
    case .movie: "İzlenecek Filmler"
    case .tv: "İzlenecek Diziler"
    case .book: "Okunacak Kitaplar"
    case .game: "Oynanacak Oyunlar"
    }
  }
}

extension MediaType {
  var pluralLabel: String {
    switch self {
    case .movie: "Filmler"
    case .tv: "Diziler"
    case .book: "Kitaplar"
    case .game: "Oyunlar"
    }
  }
}
