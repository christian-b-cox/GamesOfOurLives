/// Where a game is in the user's life. A game has exactly one status.
///
/// `PlayRecord` stores the raw string, not this enum. A status added by a later version of the app
/// syncs to this one as `.unknown`, which keeps its string, so the record still loads, and saving
/// it without changing its status writes the same string back.
public nonisolated enum PlayStatus: Hashable, Codable, Sendable {
  case notPlayed
  case wishlist
  case backlog
  case playing
  case played
  case paused
  case quit
  case beaten
  /// A status from a later version of the app. Create one with `init(rawValue:)`, which never wraps
  /// a known status's string.
  case unknown(String)

  /// The statuses this version knows, in display order.
  public static let known: [PlayStatus] = [
    .notPlayed, .wishlist, .backlog, .playing, .played, .paused, .quit, .beaten,
  ]
}

nonisolated extension PlayStatus: RawRepresentable {
  /// Never fails: a string this version doesn't know becomes `.unknown`.
  public init(rawValue: String) {
    self = Self.known.first { $0.rawValue == rawValue } ?? .unknown(rawValue)
  }

  /// The stored string. Don't rename a case's string: records in iCloud already use it.
  public var rawValue: String {
    switch self {
    case .notPlayed: "notPlayed"
    case .wishlist: "wishlist"
    case .backlog: "backlog"
    case .playing: "playing"
    case .played: "played"
    case .paused: "paused"
    case .quit: "quit"
    case .beaten: "beaten"
    case .unknown(let rawValue): rawValue
    }
  }
}
