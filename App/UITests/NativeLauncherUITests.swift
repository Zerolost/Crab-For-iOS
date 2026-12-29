import XCTest

final class NativeLauncherUITests: XCTestCase {
  private var app: XCUIApplication!

  override func setUpWithError() throws {
    continueAfterFailure = false
    XCUIDevice.shared.orientation = .landscapeRight
    app = XCUIApplication()
    app.launch()
  }

  override func tearDownWithError() throws {
    if app.state == .runningForeground {
      app.terminate()
    }
  }

  private func element(_ identifier: String) -> XCUIElement {
    app.descendants(matching: .any).matching(identifier: identifier).firstMatch
  }

  private func waitForElement(_ identifier: String, timeout: TimeInterval = 10) -> XCUIElement {
    let target: XCUIElement = element(identifier)
    XCTAssertTrue(target.waitForExistence(timeout: timeout), "Missing UI element: \(identifier)")
    return target
  }

  private func attachScreenshot(_ name: String) {
    let attachment: XCTAttachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    attachment.name=name
    attachment.lifetime = .keepAlways
    add(attachment)
  }

  func testFreshLaunchShowsNativeTitleAndCodex() throws {
    waitForElement("home.new-adventure")
    waitForElement("home.codex")
    waitForElement("window.codex")
    app.buttons["window.codex"].tap()
    let codexTitle: XCUIElement = waitForElement("codex.title")
    XCTAssertEqual(codexTitle.label, "螃蟹图鉴")
    let progress: XCUIElement = waitForElement("codex.progress")
    XCTAssertTrue(progress.label.contains("1"))
    XCTAssertTrue(progress.label.contains("52"))
    XCTAssertTrue(element("codex.tile.ferris").exists)
    XCTAssertTrue(element("codex.tile.html5").exists)
    let dragStart: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0.185, dy: 0.88))
    let dragEnd: XCUICoordinate = app.coordinate(withNormalizedOffset: CGVector(dx: 0.185, dy: 0.18))
    dragStart.press(forDuration: 0.05, thenDragTo: dragEnd)
    dragStart.press(forDuration: 0.05, thenDragTo: dragEnd)
    let close: XCUIElement = waitForElement("codex.close")
    XCTAssertTrue(close.isHittable)
    close.tap()
    XCTAssertFalse(element("codex.title").exists)
    XCTAssertTrue(element("home.new-adventure").exists)
    attachScreenshot("native-title-after-codex-dismiss")
  }

  func testUnverifiedContentRefusesNetworkDownloadAndDoesNotLaunch() throws {
    waitForElement("home.preload").tap()
    waitForElement("launcher.retry").tap()
    let blocked: XCUIElement = waitForElement("launcher.state")
    let expected: NSPredicate = NSPredicate(format: "label CONTAINS %@", "安全门禁阻止")
    let expectation: XCTNSPredicateExpectation = XCTNSPredicateExpectation(predicate: expected, object: blocked)
    XCTAssertEqual(XCTWaiter.wait(for: [expectation], timeout: 3), .completed)
    XCTAssertFalse(element("chapter.one").exists)
    XCTAssertTrue(waitForElement("launcher.detail").label.contains("Git"))
    attachScreenshot("launcher-blocks-unverified-github-content")
    waitForElement("content-launcher.close").tap()
    XCTAssertTrue(element("home.new-adventure").exists)
  }

  func testRelaunchKeepsPlayableCampaignBlocked() throws {
    waitForElement("home.new-adventure")
    element("home.new-adventure").tap()
    XCTAssertTrue(app.alerts["功能尚未对齐"].waitForExistence(timeout: 3))
    app.alerts.buttons["知道了"].tap()
    app.terminate()
    app.launch()
    waitForElement("home.new-adventure")
    XCTAssertFalse(element("intro.text").exists)
    XCTAssertFalse(element("chapter.one").exists)
    attachScreenshot("native-title-no-demo-fallback")
  }
}
