/// The `release_dates` query for one platform's US releases.
///
/// Querying release dates rather than games gets the region and the date
/// per platform directly. The game's fields come along through expansion
/// (`game.genres.name`), so the whole platform is one paged query.
enum PlatformReleaseQuery {
  static let endpoint = "release_dates"

  static let fields = [
    "date_format", "date", "y", "m",
    "game.name", "game.genres.name", "game.cover.image_id", "game.game_status",
  ].joined(separator: ",")

  /// Region and game type are filtered by IGDB, since leaving them out
  /// would fetch far more rows (DLC alone outnumbers games on recent
  /// platforms). Status is filtered after fetching (`IGDBGameStatus`):
  /// most games have none, and how a "not one of" filter treats a missing
  /// value isn't documented.
  ///
  /// `version_parent = null` drops editions ("Game of the Year Edition"),
  /// which IGDB records as versions of the main game.
  static func filter(platformID: Int) -> String {
    [
      "platform = \(platformID)",
      "release_region = \(anyOf(IGDBRegion.usRegions.map(\.rawValue)))",
      "game.game_type = \(anyOf(IGDBGameType.catalogTypes.map(\.rawValue)))",
      "game.version_parent = null",
    ].joined(separator: " & ")
  }

  /// Apicalypse's "has any of" syntax: `(1,2,3)`.
  private static func anyOf(_ ids: [Int]) -> String {
    "(" + ids.map(String.init).joined(separator: ",") + ")"
  }
}
