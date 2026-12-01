import ShelfieKit
import SwiftUI

struct HealthView: View {
  @State private var viewModel: HealthViewModel

  init(viewModel: HealthViewModel = HealthViewModel(provider: HealthClient())) {
    _viewModel = State(initialValue: viewModel)
  }

  var body: some View {
    VStack(spacing: 24) {
      Text("Shelfie")
        .font(.largeTitle.bold())
      content
        .multilineTextAlignment(.center)
    }
    .padding()
    .task { await viewModel.check() }
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .loading:
      ProgressView("Bağlanıyor…")
        .accessibilityLabel("Sunucuya bağlanılıyor")

    case .connected(let health):
      Label("Bağlı", systemImage: "checkmark.circle.fill")
        .foregroundStyle(.green)
        .font(.headline)
        .accessibilityLabel("Sunucuya bağlı")
      VStack(alignment: .leading, spacing: 8) {
        Text("API: \(health.components.app)")
          .accessibilityLabel("API durumu: \(health.components.app)")
        Text("Veritabanı: \(health.components.db)")
          .accessibilityLabel("Veritabanı durumu: \(health.components.db)")
      }

    case .failed(let error):
      Label("Bağlantı kurulamadı", systemImage: "exclamationmark.triangle.fill")
        .foregroundStyle(.orange)
        .font(.headline)
      Text(message(for: error))
      Button("Yeniden dene") {
        Task { await viewModel.check() }
      }
      .buttonStyle(.borderedProminent)
      .accessibilityLabel("Yeniden dene")
    }
  }

  private func message(for error: HealthError) -> String {
    switch error {
    case .unreachable:
      return "API'ye ulaşılamıyor. Sunucunun çalıştığından emin ol."
    case .unhealthy(let health):
      if health?.components.db == "DOWN" {
        return "Veritabanına ulaşılamıyor."
      }
      return "Sunucu sağlıksız yanıt verdi."
    }
  }
}
