import Foundation
import ShelfieKit
import SwiftUI

@main
struct ShelfieApp: App {
  private var provider: any HealthProviding {
    #if DEBUG
      if ProcessInfo.processInfo.environment["SHELFIE_UI_TEST"] == "retry" {
        return ScriptedHealthProvider()
      }
    #endif
    return HealthClient()
  }

  var body: some Scene {
    WindowGroup {
      HealthView(viewModel: HealthViewModel(provider: provider))
    }
  }
}
