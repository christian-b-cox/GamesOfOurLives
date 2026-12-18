import CatalogFiles
import Foundation
import SwiftData

/// A platform from the catalog's `index.json`, and the state of its downloaded games file.
///
/// It lives in the catalog store, a cache the app can delete and rebuild, so unlike the user
/// store's models it can use `.unique`, and changing it needs no migration: see `CatalogStore`.
@Model public final nonisolated class CatalogPlatform {
  /// Permanent: user records store it.
  @Attribute(.unique) public var slug: String
  public var igdbID: Int
  public var name: String
  public var manufacturer: String
  /// Nil where it doesn't apply, as for Arcade.
  public var generation: Int?
  public var refresh: RefreshTier
  /// The published games file's count and hash, or nil while the file hasn't been built.
  public var gameCount: Int?
  public var contentHash: String?
  /// The downloaded file's ETag, for a conditional request. Nil until the first download.
  public var etag: String?
  /// When the games file was last downloaded and imported.
  public var downloadedAt: Date?

  public init(_ entry: PlatformEntry) {
    slug = entry.slug
    igdbID = entry.igdbID
    name = entry.name
    manufacturer = entry.manufacturer
    generation = entry.generation
    refresh = entry.refresh
    gameCount = entry.file?.gameCount
    contentHash = entry.file?.contentHash
  }
}
