import Foundation

/// Gives a UI test stores of its own, so it starts from a clean state and never opens the user's.
///
/// The test makes up a UUID and passes it as `UI_TEST_RUN`. A new UUID means a new, empty folder,
/// so nothing has to be deleted, and relaunching with the same one finds the same data.
enum UITestRun {
  /// The folder for this run's stores, or nil when no UI test launched the app. Always nil in a
  /// Release build.
  static var folder: URL? {
    #if DEBUG
    guard let value = ProcessInfo.processInfo.environment["UI_TEST_RUN"] else { return nil }
    // Crash rather than fall back to the user's store.
    guard let id = UUID(uuidString: value) else { fatalError("UI_TEST_RUN isn't a UUID: \(value)") }
    return .temporaryDirectory.appending(path: "UITestRuns/\(id)", directoryHint: .isDirectory)
    #else
    return nil
    #endif
  }
}
