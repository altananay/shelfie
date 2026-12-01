import XCTest

@MainActor
final class HealthRetryUITests: XCTestCase {

  func testRetryConnectsAfterAnUnreachableAPI() {
    let app = XCUIApplication()
    app.launchEnvironment["SHELFIE_UI_TEST"] = "health-retry"
    app.launch()

    let errorTitle = app.staticTexts["Sunucuya ulaşılamıyor"]
    XCTAssertTrue(errorTitle.waitForExistence(timeout: 10))

    app.buttons["Yeniden dene"].tap()

    // The connected Label carries its accessibility label, not the visual "Bağlı".
    let connectedTitle = app.staticTexts["Sunucuya bağlı"]
    XCTAssertTrue(connectedTitle.waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["API durumu: UP"].exists)
  }
}
