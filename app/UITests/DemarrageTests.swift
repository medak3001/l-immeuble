import XCTest
final class DemarrageTests: XCTestCase {
    func testAccueil() {
        let app = XCUIApplication(); app.launchArguments = ["-reset"]; app.launch()
        XCTAssertTrue(app.buttons["bouton_nouveau"].waitForExistence(timeout: 8))
    }
}
