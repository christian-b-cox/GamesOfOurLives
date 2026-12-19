import CatalogFiles
import Foundation

/// Searches every game in the catalog by title, offline, from `search-index.json`.
///
/// It reads the index on the first search, off the main thread, and then keeps it in memory. It
/// uses the copy `CatalogService` last downloaded, or the one bundled with the app if there's none.
public actor GameSearch {
  private struct Game {
    let entry: SearchEntry
    let title: FoldedTitle
  }

  private let downloaded: SavedCatalogFile
  private let bundled: SavedCatalogFile?
  private var games: [Game]?

  /// `directory` is where a downloaded index is kept, normally Caches. If the system empties it,
  /// the bundled index is used until the next download.
  public init(directory: URL, bundledFiles: URL?) {
    downloaded = SavedCatalogFile(name: "search-index", directory: directory)
    bundled = bundledFiles.map { SavedCatalogFile(name: "search-index", directory: $0) }
  }

  /// The best matches for what the user typed, best first: see `TitleQuery` for what matches.
  ///
  /// Exact titles come first, then the most popular, with a head start for titles that begin with
  /// the query. It throws only `CancellationError`, so a search for text that the user has since
  /// changed can be dropped.
  public func games(matching text: String, limit: Int = 50) throws -> [SearchEntry] {
    try Task.checkCancellation()
    guard let query = TitleQuery(text) else { return [] }
    var hits: [(score: Int, index: Int)] = []
    let games = loadedGames()
    for (index, game) in games.enumerated() {
      guard let match = query.match(game.title) else { continue }
      hits.append((match.rawValue + (game.entry.popularity ?? 0), index))
    }
    // The index is the tie-break, so equal scores always come in the same order.
    hits.sort { ($0.score, $1.index) > ($1.score, $0.index) }
    return hits.prefix(limit).map { games[$0.index].entry }
  }

  /// The ETag of the index in use, for a conditional request.
  func etag() -> String? {
    downloaded.exists ? downloaded.etag : bundled?.etag
  }

  /// Replaces the index with a downloaded one. It's decoded first, so an unreadable file can't
  /// replace a good one.
  func replaceIndex(with data: Data, etag: String?) throws {
    let newGames = try Self.decode(data)
    try downloaded.write(data, etag: etag)
    // Before the first search, leave it on disk: most launches may never search.
    if games != nil { games = newGames }
  }

  private func loadedGames() -> [Game] {
    if let games { return games }
    var loaded = downloaded.data.flatMap { try? Self.decode($0) }
    if loaded == nil {
      // Missing, or not readable by this version of the app. Deleting it makes the next check use
      // the bundled index's ETag, not that of a file the app can't read.
      try? downloaded.delete()
      loaded = bundled?.data.flatMap { try? Self.decode($0) }
    }
    // With no index at all, stay unloaded, so that a download is picked up by the next search.
    games = loaded
    return loaded ?? []
  }

  private static func decode(_ data: Data) throws -> [Game] {
    try CatalogCoding.makeDecoder().decode(SearchIndex.self, from: data).games
      .map { Game(entry: $0, title: FoldedTitle($0.title)) }
  }
}
