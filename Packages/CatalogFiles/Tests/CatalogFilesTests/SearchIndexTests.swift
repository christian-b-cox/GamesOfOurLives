import CatalogFiles
import Testing

struct SearchIndexTests {
  static let index = SearchIndex(games: [
    SearchEntry(
      igdbID: 1068,
      title: "Super Mario Bros.",
      year: 1985,
      platforms: ["nes"],
      genres: ["Platform"],
      coverImageID: "co1x7d",
      popularity: 66
    ),
    SearchEntry(
      igdbID: 999_999,
      title: "Unannounced Game",
      year: nil,
      platforms: ["ps5"],
      genres: [],
      coverImageID: nil
    ),
  ])

  @Test func decodesFixture() throws {
    let json = #"""
      {
        "games": [
          {
            "coverImageID": "co1x7d",
            "genres": ["Platform"],
            "igdbID": 1068,
            "popularity": 66,
            "platforms": ["nes"],
            "title": "Super Mario Bros.",
            "year": 1985
          },
          {
            "genres": [],
            "igdbID": 999999,
            "platforms": ["ps5"],
            "title": "Unannounced Game"
          }
        ]
      }
      """#
    #expect(try decode(SearchIndex.self, from: json) == Self.index)
  }

  @Test func roundTrips() throws {
    #expect(try roundTrip(Self.index) == Self.index)
  }
}
