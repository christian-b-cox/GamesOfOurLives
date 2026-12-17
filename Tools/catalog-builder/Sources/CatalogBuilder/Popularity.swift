import Foundation

/// The `popularity` the catalog gives each game, from IGDB's "Played" popularity type.
///
/// Played is the share of IGDB users who marked a game as played, so its top games make an
/// all-time ranking, which is what ordering a back catalog needs. "Visits", the other broad type,
/// tracks what's trending this week. Only about a quarter of NES games have a
/// `total_rating_count`, which rules that out for old platforms.
public enum Popularity {
  /// IGDB's `popularity_types` id for Played.
  static let playedType = 4

  /// Every game's score, fetched once per run and shared by all platforms: about 100,000 rows, or
  /// about 200 requests.
  public static func fetchScores(client: IGDBClient) async throws -> [Int: Int] {
    let rows = try await client.fetchAll(
      IGDBPopularityPrimitive.self,
      from: "popularity_primitives",
      fields: "game_id,value",
      filter: "popularity_type = \(playedType)"
    )
    var scores: [Int: Int] = [:]
    for row in rows {
      guard let score = score(playedShare: row.value) else { continue }
      scores[row.gameID] = max(scores[row.gameID] ?? 0, score)
    }
    return scores
  }

  /// 10 points per factor of 10, so the top game today (a share of about 0.004) scores 76 and each
  /// point is about a 26% change. IGDB recalculates the share daily; a score this coarse moves
  /// rarely, so files stay byte-stable. `nil` for a share of zero or less.
  static func score(playedShare: Double) -> Int? {
    guard playedShare > 0 else { return nil }
    return max(0, Int((100 + 10 * log10(playedShare)).rounded()))
  }
}
