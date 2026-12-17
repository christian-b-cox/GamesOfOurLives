import CatalogFiles
import Testing

@testable import CatalogBuilder

struct PlatformSelectionTests {
  static let config = CatalogConfig(platforms: [
    platform(18, "nes", .monthly),
    platform(167, "ps5", .daily),
    platform(130, "switch", .daily),
  ])

  static func platform(_ igdbID: Int, _ slug: String, _ refresh: RefreshTier) -> PlatformConfig {
    PlatformConfig(igdbID: igdbID, slug: slug, name: slug, manufacturer: "", refresh: refresh)
  }

  static func slugs(_ selector: String) throws -> [String] {
    try PlatformSelection.select(selector, from: config).map(\.slug)
  }

  @Test func selectsAll() throws {
    #expect(try Self.slugs("all") == ["nes", "ps5", "switch"])
  }

  @Test func selectsATier() throws {
    #expect(try Self.slugs("daily") == ["ps5", "switch"])
    #expect(try Self.slugs("monthly") == ["nes"])
  }

  @Test func selectsSlugsInConfigOrder() throws {
    #expect(try Self.slugs("switch,nes") == ["nes", "switch"])
  }

  @Test func rejectsAnUnknownSlug() {
    #expect(throws: CatalogBuilderError.unknownPlatform("snes")) {
      try Self.slugs("nes,snes")
    }
  }
}
