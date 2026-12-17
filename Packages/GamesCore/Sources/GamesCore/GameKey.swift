import Foundation

/// Identifies a game across the IGDB catalog and the user's custom games.
///
/// Persisted as its `rawValue` (`"igdb:<id>"` or `"custom:<uuid>"`), because
/// SwiftData/CloudKit models store a plain `String`. `Codable` uses the same string.
public nonisolated enum GameKey: Hashable, Codable, Sendable {
  case igdb(Int)
  case custom(UUID)
}

nonisolated extension GameKey: RawRepresentable {
  public init?(rawValue: String) {
    let parts = rawValue.split(separator: ":", maxSplits: 1)
    guard parts.count == 2 else { return nil }
    let (scheme, value) = (parts[0], parts[1])
    switch scheme {
    case "igdb":
      // Require canonical digits so that "igdb:+5" or "igdb:05" can't
      // alias "igdb:5" (the raw string is used as an identity key).
      guard let id = Int(value), id > 0, String(id) == value else { return nil }
      self = .igdb(id)
    case "custom":
      guard let uuid = UUID(uuidString: String(value)) else { return nil }
      self = .custom(uuid)
    default:
      return nil
    }
  }

  public var rawValue: String {
    switch self {
    case .igdb(let id): "igdb:\(id)"
    case .custom(let uuid): "custom:\(uuid.uuidString)"
    }
  }
}
