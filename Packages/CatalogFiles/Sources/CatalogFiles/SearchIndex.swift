/// `v1/search-index.json`: a slim list of every game, for global search.
///
/// An object rather than a bare array, so fields can be added later.
public struct SearchIndex: Codable, Hashable, Sendable {
  /// Sorted by `igdbID` (the builder's job), so output is stable.
  public var games: [SearchEntry]

  public init(games: [SearchEntry]) {
    self.games = games
  }
}
