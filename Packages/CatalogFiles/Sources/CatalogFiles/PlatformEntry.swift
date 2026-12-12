/// One platform's metadata, and where to find its games.
public struct PlatformEntry: Codable, Hashable, Sendable {
  public var igdbID: Int
  /// Stable identifier; also the file name `v1/platforms/<slug>.json`.
  public var slug: String
  public var name: String
  public var manufacturer: String
  /// Console generation, or `nil` where it doesn't apply (e.g. Arcade).
  public var generation: Int?
  public var refresh: RefreshTier
  /// The platform's games file, or `nil` when there is none (Arcade with
  /// `catalog: none`), in which case the app offers manual add only.
  public var file: PlatformFileInfo?

  public init(
    igdbID: Int,
    slug: String,
    name: String,
    manufacturer: String,
    generation: Int?,
    refresh: RefreshTier,
    file: PlatformFileInfo?
  ) {
    self.igdbID = igdbID
    self.slug = slug
    self.name = name
    self.manufacturer = manufacturer
    self.generation = generation
    self.refresh = refresh
    self.file = file
  }
}
