import CatalogFiles
import Foundation
import Testing

@testable import CatalogBuilder

struct CatalogAssemblerTests {
  static let config = CatalogConfig(platforms: [
    PlatformConfig(
      igdbID: 167, slug: "ps5", name: "PlayStation 5", manufacturer: "Sony", generation: 9,
      refresh: .daily
    ),
    PlatformConfig(
      igdbID: 18, slug: "nes", name: "NES", manufacturer: "Nintendo", generation: 3,
      refresh: .monthly
    ),
  ])
  static let then = Date(timeIntervalSince1970: 1_700_000_000)
  static let now = Date(timeIntervalSince1970: 1_800_000_000)

  static func game(
    _ id: Int,
    _ title: String,
    _ date: String?,
    genres: [String] = [],
    popularity: Int? = nil
  ) -> GameEntry {
    GameEntry(
      igdbID: id,
      title: title,
      usReleaseDate: date.flatMap(ReleaseDate.init),
      genres: genres,
      coverImageID: nil,
      popularity: popularity
    )
  }

  static let nes = PlatformFile(slug: "nes", games: [game(1068, "Super Mario Bros.", "1985-10-18")])

  static func index(nesFile: PlatformFile?, previous: CatalogIndex?) throws -> CatalogIndex {
    let files = try nesFile.map { ["nes": try EncodedPlatformFile($0)] } ?? [:]
    return CatalogAssembler.makeIndex(config: config, files: files, previous: previous, now: now)
  }

  @Test func indexIsSortedByIGDBIDWithNilForUnbuiltPlatforms() throws {
    let index = try Self.index(nesFile: Self.nes, previous: nil)
    #expect(index.platforms.map(\.slug) == ["nes", "ps5"])
    #expect(index.platforms[0].file?.gameCount == 1)
    #expect(index.platforms[0].file?.updatedAt == Self.now)
    #expect(index.platforms[1].file == nil)
    #expect(index.platforms[0].name == "NES")
    #expect(index.platforms[0].generation == 3)
  }

  @Test func keepsUpdatedAtWhenTheHashIsUnchanged() throws {
    var previous = try Self.index(nesFile: Self.nes, previous: nil)
    previous.platforms[0].file?.updatedAt = Self.then
    let index = try Self.index(nesFile: Self.nes, previous: previous)
    #expect(index.platforms[0].file?.updatedAt == Self.then)
    #expect(index == previous)
  }

  @Test func usesNowWhenTheHashChanges() throws {
    var previous = try Self.index(nesFile: Self.nes, previous: nil)
    previous.platforms[0].file?.updatedAt = Self.then
    var changed = Self.nes
    changed.games[0].title = "Super Mario Bros"
    let index = try Self.index(nesFile: changed, previous: previous)
    #expect(index.platforms[0].file?.updatedAt == Self.now)
    #expect(index.platforms[0].file?.contentHash != previous.platforms[0].file?.contentHash)
  }

  @Test func mergesAGameAcrossPlatforms() {
    let nes = PlatformFile(
      slug: "nes",
      games: [
        Self.game(1068, "Super Mario Bros.", "1985-10-18", genres: ["Platform"], popularity: 66)
      ]
    )
    let ps5 = PlatformFile(
      slug: "ps5",
      games: [
        Self.game(
          1068, "Super Mario Bros.", "2021", genres: ["Arcade", "Platform"], popularity: 66),
        Self.game(2000, "Upcoming", nil),
      ]
    )
    let index = CatalogAssembler.makeSearchIndex([ps5, nes])
    #expect(
      index.games == [
        SearchEntry(
          igdbID: 1068,
          title: "Super Mario Bros.",
          year: 1985,
          platforms: ["nes", "ps5"],
          genres: ["Arcade", "Platform"],
          coverImageID: nil,
          popularity: 66
        ),
        SearchEntry(
          igdbID: 2000,
          title: "Upcoming",
          year: nil,
          platforms: ["ps5"],
          genres: [],
          coverImageID: nil
        ),
      ]
    )
  }

  @Test func searchIndexIsByteStableWhateverTheGameOrder() throws {
    let games = [Self.game(1, "A", "2000"), Self.game(2, "B", "2001"), Self.game(3, "C", nil)]
    let forward = CatalogAssembler.makeSearchIndex([PlatformFile(slug: "x", games: games)])
    let backward = CatalogAssembler.makeSearchIndex([
      PlatformFile(slug: "x", games: games.reversed())
    ])
    let encoder = CatalogCoding.makeEncoder()
    #expect(try encoder.encode(forward) == encoder.encode(backward))
  }
}
