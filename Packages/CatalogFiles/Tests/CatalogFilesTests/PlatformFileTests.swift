import CatalogFiles
import Testing

struct PlatformFileTests {
  static let games = [
    GameEntry(
      igdbID: 1068,
      title: "Super Mario Bros.",
      usReleaseDate: ReleaseDate(year: 1985, month: 10, day: 18),
      genres: ["Platform"],
      coverImageID: "co1x7d",
      popularity: 66
    ),
    GameEntry(
      igdbID: 999_999,
      title: "Unannounced Game",
      usReleaseDate: nil,
      genres: [],
      coverImageID: nil
    ),
  ]
  static let file = PlatformFile(slug: "nes", games: games)

  @Test func decodesFixture() throws {
    let json = #"""
      {
        "games": [
          {
            "coverImageID": "co1x7d",
            "genres": ["Platform"],
            "igdbID": 1068,
            "popularity": 66,
            "title": "Super Mario Bros.",
            "usReleaseDate": "1985-10-18"
          },
          {
            "genres": [],
            "igdbID": 999999,
            "title": "Unannounced Game"
          }
        ],
        "slug": "nes"
      }
      """#
    #expect(try decode(PlatformFile.self, from: json) == Self.file)
  }

  @Test func roundTrips() throws {
    #expect(try roundTrip(Self.file) == Self.file)
  }
}
