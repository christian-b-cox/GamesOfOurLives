/// Ids in IGDB's `game_statuses` table (the old `games.status` enum
/// values; see `IGDBDateFormat`). Only the ones the builder uses.
enum IGDBGameStatus: Int {
  case cancelled = 6
  case rumored = 7

  /// Games that never came out, even if they have a planned date.
  static let excluded: Set<Int> = [cancelled.rawValue, rumored.rawValue]
}
