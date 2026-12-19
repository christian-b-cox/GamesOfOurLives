import Foundation

/// A catalog file on disk with the ETag it was served with, as `<name>.json` and `<name>.etag`.
///
/// The app's bundle has the same pair for each bundled file: see `Scripts/bundle-catalog.sh`.
nonisolated struct SavedCatalogFile: Sendable {
  private let jsonURL: URL
  private let etagURL: URL

  init(name: String, directory: URL) {
    jsonURL = directory.appending(path: "\(name).json")
    etagURL = directory.appending(path: "\(name).etag")
  }

  var exists: Bool { FileManager.default.fileExists(atPath: jsonURL.path(percentEncoded: false)) }

  /// The file's contents, or nil if there's no file.
  var data: Data? { try? Data(contentsOf: jsonURL) }

  /// The file's ETag, or nil if there's no file to go with it.
  var etag: String? {
    guard exists, let text = try? String(contentsOf: etagURL, encoding: .utf8) else { return nil }
    let etag = text.trimmingCharacters(in: .whitespacesAndNewlines)
    return etag.isEmpty ? nil : etag
  }

  /// Replaces the file. The old ETag goes first and the new one comes last, so if the app is killed
  /// in between, the file has no ETag and is downloaded again. It never has another file's ETag,
  /// which the server could answer with "not modified" from then on.
  func write(_ data: Data, etag: String?) throws {
    try deleteIfPresent(etagURL)
    try data.write(to: jsonURL, options: .atomic)
    if let etag { try Data(etag.utf8).write(to: etagURL, options: .atomic) }
  }

  func delete() throws {
    try deleteIfPresent(etagURL)
    try deleteIfPresent(jsonURL)
  }

  private func deleteIfPresent(_ url: URL) throws {
    do {
      try FileManager.default.removeItem(at: url)
    } catch CocoaError.fileNoSuchFile {}
  }
}
