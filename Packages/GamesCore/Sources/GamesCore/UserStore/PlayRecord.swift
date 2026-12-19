import Foundation
import SwiftData

extension UserSchemaV1 {
  /// A game the user has reviewed: its status, and the platform it's on.
  ///
  /// There's one per game, because a status belongs to the game, not to a platform. A game that has
  /// a record has been reviewed, Not Played included.
  @Model public final nonisolated class PlayRecord {
    /// Tells copies of the same record apart. Two devices can each create one before they sync, and
    /// a later dedupe keeps the copy with the lowest `id`, which is the same on every device.
    public private(set) var id: UUID = UUID()
    /// A `GameKey`'s raw value. It isn't `.unique`, because CloudKit can't enforce that: two
    /// devices can each create a record for the same game. A later dedupe will merge them.
    public private(set) var gameKey: String = ""
    /// A `PlayStatus` raw value. Read and write it through `status`; predicates use this string.
    public private(set) var statusRawValue: String = PlayStatus.notPlayed.rawValue
    /// The platform's catalog slug. Backlog needs one; Wishlist may leave it out.
    public var platformSlug: String?
    /// When the status or platform last changed. A dedupe will keep the latest values.
    public var updatedAt: Date = Date.now

    // The game's snapshot. Read and write all of it through `snapshot`.
    public private(set) var title: String = ""
    public private(set) var year: Int?
    public private(set) var genres: [String] = []
    public private(set) var coverImageID: String?

    public init(
      gameKey: GameKey, status: PlayStatus, platformSlug: String? = nil, snapshot: GameSnapshot
    ) {
      self.gameKey = gameKey.rawValue
      self.statusRawValue = status.rawValue
      self.platformSlug = platformSlug
      self.snapshot = snapshot
    }

    public var status: PlayStatus {
      get { PlayStatus(rawValue: statusRawValue) }
      set { statusRawValue = newValue.rawValue }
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
  }
}
