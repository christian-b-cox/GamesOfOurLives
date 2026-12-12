import Foundation

/// Describes a published `v1/platforms/<slug>.json`.
public struct PlatformFileInfo: Codable, Hashable, Sendable {
  public var gameCount: Int
  /// SHA-256 of the encoded platform file, as lowercase hex.
  public var contentHash: String
  /// When `contentHash` last changed.
  public var updatedAt: Date

  public init(gameCount: Int, contentHash: String, updatedAt: Date) {
    self.gameCount = gameCount
    self.contentHash = contentHash
    self.updatedAt = updatedAt
  }
}
