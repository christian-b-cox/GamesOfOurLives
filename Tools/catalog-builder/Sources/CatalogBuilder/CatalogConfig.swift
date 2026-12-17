import Yams

/// `platforms.yml`: every platform in the catalog, in the order written.
public struct CatalogConfig: Decodable, Hashable, Sendable {
  public var platforms: [PlatformConfig]

  /// Parses and checks the YAML. Fails on a bad slug or a repeated slug or igdbID, naming it.
  public init(yaml: String) throws {
    self = try YAMLDecoder().decode(CatalogConfig.self, from: yaml)
    var slugs: Set<String> = []
    var ids: Set<Int> = []
    for platform in platforms {
      guard PlatformConfig.isValidSlug(platform.slug) else {
        throw CatalogBuilderError.invalidConfig("invalid slug \"\(platform.slug)\"")
      }
      guard slugs.insert(platform.slug).inserted else {
        throw CatalogBuilderError.invalidConfig("slug \(platform.slug) appears twice")
      }
      guard ids.insert(platform.igdbID).inserted else {
        throw CatalogBuilderError.invalidConfig("igdbID \(platform.igdbID) appears twice")
      }
    }
  }
}
