import CatalogFiles

/// Which platforms a run builds.
public enum PlatformSelection {
  /// `all`, a refresh tier (`daily`, `monthly`), or slugs separated by commas, in config order.
  public static func select(
    _ selector: String,
    from config: CatalogConfig
  ) throws -> [PlatformConfig] {
    if selector == "all" {
      return config.platforms
    }
    if let tier = RefreshTier(rawValue: selector) {
      return config.platforms.filter { $0.refresh == tier }
    }
    let slugs = Set(selector.split(separator: ",").map(String.init))
    let known = Set(config.platforms.map(\.slug))
    if let unknown = slugs.subtracting(known).sorted().first {
      throw CatalogBuilderError.unknownPlatform(unknown)
    }
    return config.platforms.filter { slugs.contains($0.slug) }
  }
}
