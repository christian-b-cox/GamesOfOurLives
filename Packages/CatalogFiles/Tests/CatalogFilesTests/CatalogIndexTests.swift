import Foundation
import Testing
import CatalogFiles

struct CatalogIndexTests {
  // 2026-12-01T06:00:00Z
  static let updatedAt = Date(timeIntervalSince1970: 1_796_104_800)

  static let index = CatalogIndex(platforms: [
    PlatformEntry(
      igdbID: 18,
      slug: "nes",
      name: "Nintendo Entertainment System",
      manufacturer: "Nintendo",
      generation: 3,
      refresh: .monthly,
      file: PlatformFileInfo(gameCount: 2, contentHash: "abc123", updatedAt: updatedAt)
    ),
    PlatformEntry(
      igdbID: 52,
      slug: "arcade",
      name: "Arcade",
      manufacturer: "Various",
      generation: nil,
      refresh: .daily,
      file: nil
    ),
  ])

  @Test func decodesFixture() throws {
    // Includes an unknown key: newer files must still decode in older apps.
    let json = #"""
      {
        "platforms": [
          {
            "file": {
              "contentHash": "abc123",
              "gameCount": 2,
              "updatedAt": "2026-12-01T06:00:00Z"
            },
            "futureField": true,
            "generation": 3,
            "igdbID": 18,
            "manufacturer": "Nintendo",
            "name": "Nintendo Entertainment System",
            "refresh": "monthly",
            "slug": "nes"
          },
          {
            "igdbID": 52,
            "manufacturer": "Various",
            "name": "Arcade",
            "refresh": "daily",
            "slug": "arcade"
          }
        ]
      }
      """#
    #expect(try decode(CatalogIndex.self, from: json) == Self.index)
  }

  @Test func roundTrips() throws {
    #expect(try roundTrip(Self.index) == Self.index)
  }
}
