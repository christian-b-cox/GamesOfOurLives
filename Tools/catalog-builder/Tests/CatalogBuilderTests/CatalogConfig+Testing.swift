@testable import CatalogBuilder

extension CatalogConfig {
  /// A config built in code, skipping the YAML and its checks.
  init(platforms: [PlatformConfig]) {
    self = try! CatalogConfig(yaml: "platforms: []")
    self.platforms = platforms
  }
}
