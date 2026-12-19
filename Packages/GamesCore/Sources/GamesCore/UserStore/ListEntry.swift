import Foundation
import SwiftData

extension UserSchemaV1 {
  /// A game's place on a list. A list holds games, not platforms, so a game is on it once.
  @Model public final nonisolated class ListEntry {
    /// Tells copies of the same entry apart. Two devices can each create one before they sync, and
    /// a later dedupe keeps the copy with the lowest `id`, which is the same on every device.
    public private(set) var id: UUID = UUID()
    /// A `GameKey`'s raw value.
    public private(set) var gameKey: String = ""
    /// The entry's fractional position. `Ranking` chooses it.
    public var position: Double = 0
    public var addedAt: Date = Date.now
    /// Optional, as CloudKit requires of every relationship. Its inverse is `GameList.entries`.
    public var list: GameList?

    // The game's snapshot. Read and write all of it through `snapshot`.
    public private(set) var title: String = ""
    public private(set) var year: Int?
    public private(set) var genres: [String] = []
    public private(set) var coverImageID: String?

    public init(gameKey: GameKey, position: Double, snapshot: GameSnapshot) {
      self.gameKey = gameKey.rawValue
      self.position = position
      self.snapshot = snapshot
    }

    public var snapshot: GameSnapshot {
      get {
        GameSnapshot(title: title, year: year, genres: genres, coverImageID: coverImageID)
      }
      set {
        title = newValue.title
        year = newValue.year
        genres = newValue.genres
        coverImageID = newValue.coverImageID
      }
    }

    public var sortKey: Ranking.SortKey {
      Ranking.SortKey(position: position, gameKey: gameKey)
    }

    /// The ranked order, the same as `Ranking.SortKey`'s: by position, then by game key.
    ///
    /// The game key uses `.lexical`, which compares code points. A `SortDescriptor`'s default for
    /// strings is `.localizedStandard`, which depends on the device's locale, so two devices could
    /// order tied entries differently.
    public static var rankOrder: [SortDescriptor<ListEntry>] {
      [SortDescriptor(\.position), SortDescriptor(\.gameKey, comparator: .lexical)]
    }
  }
}
