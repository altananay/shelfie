import Foundation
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
    .task {
      // Unit-test hosts stay offline; the UI test opts in with its scripted provider.
      let environment = ProcessInfo.processInfo.environment
      if environment["XCTestConfigurationFilePath"] != nil,
        environment["SHELFIE_UI_TEST"] == nil
      {
        return
      }
      await viewModel.check()
    }
  }

  @ViewBuilder
  private var content: some View {
    switch viewModel.state {
    case .loading:
      ProgressView("Bağlanıyor…")
        .accessibilityLabel("Sunucuya bağlanılıyor")

    case .connected(let health):
      Label("Bağlı", systemImage: "checkmark.circle.fill")
        .foregroundStyle(AuthTheme.statusSuccess)
        .font(.headline)
        .accessibilityLabel("Sunucuya bağlı")
      VStack(alignment: .leading, spacing: 8) {
        Text("API: \(health.components.app)")
          .accessibilityLabel("API durumu: \(health.components.app)")
        Text("Veritabanı: \(health.components.db)")
          .accessibilityLabel("Veritabanı durumu: \(health.components.db)")
      }

    case .failed(let error):
      Label(title(for: error), systemImage: "exclamationmark.triangle.fill")
        .foregroundStyle(AuthTheme.statusWarning)
        .font(.headline)
      Text(message(for: error))
      Button("Yeniden dene") {
        Task { await viewModel.check() }
      }
      .buttonStyle(.borderedProminent)
      .accessibilityLabel("Yeniden dene")
    }
  }

  private func title(for error: HealthError) -> String {
    switch error {
    case .unreachable:
      return "Sunucuya ulaşılamıyor"
    case .unhealthy(let health):
      return health?.components.db == "DOWN" ? "Veritabanına ulaşılamıyor" : "Sunucu sağlıksız"
    }
  }

  private func message(for error: HealthError) -> String {
    switch error {
    case .unreachable:
      return "Sunucunun çalıştığından ve ağa bağlı olduğundan emin ol."
    case .unhealthy(let health):
      if health?.components.db == "DOWN" {
        return "Sunucu ayakta; veritabanı yanıt vermiyor."
      }
      return "Sunucu sağlıksız yanıt verdi."
    }
  }
}
