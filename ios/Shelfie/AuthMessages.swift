import ShelfieKit
import SwiftUI

extension AuthError {
  var message: String {
    switch self {
    case .invalidCredentials:
      return "E-posta/kullanıcı adı veya parola hatalı."
    case .accountExists:
      return "Yerel hesap zaten kurulmuş."
    case .rateLimited(let retryAfter):
      if let retryAfter {
        return "Çok fazla deneme. \(retryAfter) saniye sonra yeniden deneyin."
      }
      return "Çok fazla deneme. Biraz sonra yeniden deneyin."
    case .unauthorized:
      return "Oturum doğrulanamadı; yeniden giriş yapın."
    case .sessionExpired:
      return "Oturum süresi doldu; yeniden giriş yapın."
    case .validation(let detail):
      return detail
    case .biometricsUnavailable:
      return "Face ID kullanılamıyor. Parolayla giriş yapabilirsiniz."
    case .biometricsCancelled:
      return "Face ID iptal edildi. Parolayla giriş yapabilirsiniz."
    case .unreachable:
      return "Sunucuya ulaşılamıyor. Mac'te backend çalışıyor mu?"
    case .server:
      return "Sunucu hatası; yeniden deneyin."
    }
  }
}
