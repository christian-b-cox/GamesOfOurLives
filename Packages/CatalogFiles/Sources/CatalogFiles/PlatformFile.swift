/// `v1/platforms/<slug>.json`: every US-released game on one platform.
public struct PlatformFile: Codable, Hashable, Sendable {
  public var slug: String
  /// Sorted by `igdbID` (the builder's job), so output is stable.
  public var games: [GameEntry]

  public init(slug: String, games: [GameEntry]) {
    self.slug = slug
    self.games = games
  }
}
