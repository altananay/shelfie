import ShelfieKit
import SwiftUI

extension CatalogError {
  var message: String {
    switch self {
    case .unauthorized:
      return "Oturum süresi doldu; uygulamayı yeniden açın."
    case .duplicate:
      return "Bu kayıt zaten kütüphanede."
    case .providerUnavailable:
      return "Katalog sağlayıcısına ulaşılamıyor."
    case .validation(let detail):
      return detail
    case .notFound:
      return "Kayıt bulunamadı."
    case .unreachable:
      return "Sunucuya ulaşılamıyor. Mac'te backend çalışıyor mu?"
    case .server:
      return "Sunucu hatası; yeniden deneyin."
    }
  }
}

extension MediaType {
  var tint: SwiftUI.Color {
    switch self {
    case .movie: AuthTheme.navy
    case .tv: AuthTheme.purple
    case .book: AuthTheme.brown
    case .game: AuthTheme.green
    }
  }
}
