import Testing
import CatalogFiles

struct CatalogCodingTests {
  /// Stable bytes are what make content hashes meaningful.
  @Test func encodesSortedKeysAndOmitsNils() throws {
    let index = SearchIndex(games: [
      SearchEntry(
        igdbID: 1,
        title: "A/B",
        year: nil,
        platforms: ["nes"],
        genres: ["Puzzle"],
        coverImageID: nil
      ),
    ])
    let data = try CatalogCoding.makeEncoder().encode(index)
    #expect(
      String(decoding: data, as: UTF8.self)
        == #"{"games":[{"genres":["Puzzle"],"igdbID":1,"platforms":["nes"],"title":"A/B"}]}"#
    )
  }
}
