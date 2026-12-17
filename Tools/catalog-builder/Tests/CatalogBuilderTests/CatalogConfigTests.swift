import Foundation
import Testing

@testable import CatalogBuilder

struct CatalogConfigTests {
  @Test func decodesAllFields() throws {
    let config = try CatalogConfig(
      yaml: """
        platforms:
          - { igdbID: 18, slug: nes, name: NES, manufacturer: Nintendo, generation: 3, \
        refresh: monthly, regionFilter: false, lastYear: 1995 }
        """
    )
    #expect(
      config.platforms == [
        PlatformConfig(
          igdbID: 18,
          slug: "nes",
          name: "NES",
          manufacturer: "Nintendo",
          generation: 3,
          refresh: .monthly,
          regionFilter: false,
          lastYear: 1995
        )
      ]
    )
  }

  @Test func regionFilterDefaultsToTrue() throws {
    let config = try CatalogConfig(yaml: Self.yaml(slug: "ps5", igdbID: 167))
    #expect(config.platforms.first?.regionFilter == true)
  }

  @Test(arguments: ["NES", "../x", ""])
  func rejectsInvalidSlug(_ slug: String) {
    #expect(throws: CatalogBuilderError.invalidConfig("invalid slug \"\(slug)\"")) {
      try CatalogConfig(yaml: Self.yaml(slug: "\"\(slug)\"", igdbID: 1))
    }
  }

  @Test func rejectsDuplicateSlug() {
    let yaml = Self.yaml(slug: "nes", igdbID: 18) + "\n" + Self.entry(slug: "nes", igdbID: 19)
    #expect(throws: CatalogBuilderError.invalidConfig("slug nes appears twice")) {
      try CatalogConfig(yaml: yaml)
    }
  }

  @Test func rejectsDuplicateIGDBID() {
    let yaml = Self.yaml(slug: "nes", igdbID: 18) + "\n" + Self.entry(slug: "snes", igdbID: 18)
    #expect(throws: CatalogBuilderError.invalidConfig("igdbID 18 appears twice")) {
      try CatalogConfig(yaml: yaml)
    }
  }

  /// A broken edit to the real file fails here, in CI, rather than in the scheduled run.
  @Test func repoConfigIsValid() throws {
    let url = URL(filePath: #filePath)
      .deletingLastPathComponent()
      .appending(path: "../../platforms.yml")
    let config = try CatalogConfig(yaml: String(contentsOf: url, encoding: .utf8))
    #expect(config.platforms.count == 31)
  }

  private static func yaml(slug: String, igdbID: Int) -> String {
    "platforms:\n" + entry(slug: slug, igdbID: igdbID)
  }

  private static func entry(slug: String, igdbID: Int) -> String {
    "  - { igdbID: \(igdbID), slug: \(slug), name: X, manufacturer: Y, refresh: daily }"
  }
}
