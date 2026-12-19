import CatalogFiles
import Foundation

/// Stand-ins for the app's Caches folder and its bundle, deleted when the test ends.
final nonisolated class TestFolder: Sendable {
  let caches: URL
  let bundle: URL
  private let root: URL

  init() throws {
    root = .temporaryDirectory.appending(path: "GamesCoreTests-\(UUID().uuidString)")
    caches = root.appending(path: "caches")
    bundle = root.appending(path: "bundle")
    for folder in [caches, bundle] {
      try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }
  }

  deinit { try? FileManager.default.removeItem(at: root) }

  func bundle(_ data: Data, name: String, etag: String) throws {
    try data.write(to: bundle.appending(path: "\(name).json"))
    try Data(etag.utf8).write(to: bundle.appending(path: "\(name).etag"))
  }
}

/// An encoded search index of games with these titles, whose ids count up from 1.
nonisolated func searchIndex(_ titles: [String], popularity: [String: Int] = [:]) throws -> Data {
  let games = titles.enumerated().map { index, title in
    SearchEntry(
      igdbID: index + 1, title: title, year: nil, platforms: [], genres: [], coverImageID: nil,
      popularity: popularity[title])
  }
  return try CatalogCoding.makeEncoder().encode(SearchIndex(games: games))
}
