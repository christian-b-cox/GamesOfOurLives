import XCTest

#if !DEBUG
#error("A Release build of the app ignores UI_TEST_RUN, so these tests would change real data.")
#endif

/// XCTest, because Swift Testing can't run UI tests.
@MainActor
final class FavoritePlatformsUITests: XCTestCase {
  private let app = XCUIApplication()

  override func setUp() async throws {
    continueAfterFailure = false
    // A new run has new, empty stores. Relaunching keeps the environment, and so the stores.
    app.launchEnvironment["UI_TEST_RUN"] = UUID().uuidString
  }

  func testFavoritesKeepTheirOrderAfterARelaunch() {
    app.launch()
    openPlatforms()
    XCTAssertTrue(
      row("NES").waitForExistence(timeout: 20),
      "No platforms. If the build warned that it couldn't download index.json, build it again.")
    XCTAssertTrue(favoritesHint.exists, "The test should start with no favorites.")

    for name in ["NES", "Game Boy", "Super NES"] { favorite(name) }
    waitForCards(["NES", "Game Boy", "Super NES"])

    app.buttons["Edit"].tap()
    XCTAssertTrue(app.buttons["Reorder Super NES"].waitForExistence(timeout: 5))
    dragSuperNESToTheTop()
    app.buttons["Done"].tap()
    // Not alphabetical, nor the order they were added in, so only the drag explains it.
    waitForCards(["Super NES", "NES", "Game Boy"])

    app.terminate()
    app.launch()
    openPlatforms()
    waitForCards(["Super NES", "NES", "Game Boy"])
  }

  private var favoritesHint: XCUIElement {
    app.staticTexts["Swipe or touch and hold a platform to add it here."]
  }

  /// A platform's row in its manufacturer's section.
  private func row(_ name: String) -> XCUIElement {
    app.cells.containing(.staticText, identifier: name).firstMatch
  }

  private func openPlatforms() {
    let tab = app.tabBars.buttons["Platforms"]
    XCTAssertTrue(tab.waitForExistence(timeout: 20))
    tab.tap()
  }

  private func favorite(_ name: String) {
    // The cell, because a swipe on a label as short as "NES" counts as a tap.
    row(name).swipeRight()
    let button = app.buttons["Favorite"]
    XCTAssertTrue(button.waitForExistence(timeout: 5))
    button.tap()
    XCTAssertTrue(card(name).waitForExistence(timeout: 5), "\(name) wasn't added.")
  }

  /// Checks the rows too, so a failure shows whether the drag or saving the new order went wrong.
  private func dragSuperNESToTheTop() {
    // Slow, and held at the end, because the list ignores a quick drag.
    app.buttons["Reorder Super NES"].press(
      forDuration: 0.5, thenDragTo: app.buttons["Reorder NES"], withVelocity: .slow,
      thenHoldForDuration: 0.5)
    let handles = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Reorder '"))
    XCTAssertTrue(
      wait(upTo: 3) { handles.firstMatch.label == "Reorder Super NES" },
      "The drag didn't move Super NES to the top.")
  }

  /// A favorite's card, labelled like "Nintendo, NES, 895 games".
  private func card(_ name: String) -> XCUIElement {
    app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Nintendo, \(name), "))
      .firstMatch
  }

  /// Waits for the favorites to be exactly these, in this order.
  private func waitForCards(
    _ names: [String], file: StaticString = #filePath, line: UInt = #line
  ) {
    let cards = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Nintendo, '"))
    func shown() -> [String] {
      cards.allElementsBoundByIndex.map { $0.label.components(separatedBy: ", ")[1] }
    }
    _ = wait(upTo: 10) { shown() == names }
    XCTAssertEqual(shown(), names, file: file, line: line)
  }

  /// Checks repeatedly, and returns whether `condition` became true in time.
  private func wait(upTo seconds: TimeInterval, until condition: () -> Bool) -> Bool {
    let deadline = Date.now + seconds
    while !condition() {
      if Date.now > deadline { return false }
      RunLoop.current.run(until: .now + 0.1)
    }
    return true
  }
}
