/// `v1/index.json`: every platform in the catalog.
///
/// Deliberately has no "generated at" time: the builder publishes only when
/// a file's bytes change, so nothing in a file may change on every run.
public struct CatalogIndex: Codable, Hashable, Sendable {
  public var platforms: [PlatformEntry]

  public init(platforms: [PlatformEntry]) {
    self.platforms = platforms
  }
}
