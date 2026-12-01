import Foundation
import ShelfieKit
import SwiftUI

@main
struct ShelfieApp: App {
  private var provider: any HealthProviding {
    #if DEBUG
      if ProcessInfo.processInfo.environment["SHELFIE_UI_TEST"] == "health-retry" {
        return ScriptedHealthProvider()
      }
    #endif
    return HealthClient()
  }

  var body: some Scene {
    WindowGroup {
      #if DEBUG
        if ProcessInfo.processInfo.environment["SHELFIE_UI_TEST"] == "health-retry" {
          HealthView(viewModel: HealthViewModel(provider: provider))
        } else if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
          // Unit-test host: never start auth/network work from the launched shell.
          Color.clear
        } else {
          AuthRootView()
        }
      #else
        AuthRootView()
      #endif
    }
  }
}
