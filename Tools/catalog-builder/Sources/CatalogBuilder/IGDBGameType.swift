/// Ids in IGDB's `game_types` table (the old `games.category` enum
/// values; see `IGDBDateFormat`).
enum IGDBGameType: Int, CaseIterable {
  case mainGame = 0
  case dlcAddon = 1
  case expansion = 2
  case bundle = 3
  case standaloneExpansion = 4
  case mod = 5
  case episode = 6
  case season = 7
  case remake = 8
  case remaster = 9
  case expandedGame = 10
  case port = 11
  case fork = 12
  case pack = 13
  case update = 14

  /// Types that are games someone would rank, each its own entry: a remake,
  /// remaster or port is a different game from the original, and an
  /// expansion (e.g. Shadow of the Erdtree) is a large addition people rank
  /// on its own. Leaves out smaller add-ons (DLC, packs, updates, mods),
  /// collections (bundles) and parts of a game (episodes, seasons).
  static let catalogTypes: [IGDBGameType] = [
    .mainGame, .expansion, .standaloneExpansion, .remake, .remaster, .expandedGame, .port,
  ]
}
