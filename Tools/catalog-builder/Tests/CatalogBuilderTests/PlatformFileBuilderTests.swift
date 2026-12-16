import CatalogFiles
import Foundation
import Testing

@testable import CatalogBuilder

struct PlatformFileBuilderTests {
  /// Shaped like a real `release_dates` response for the query's fields
  /// (ids and values made up).
  static let response = #"""
    [
      {
        "id": 101, "date_format": 0, "date": 498441600, "y": 1985, "m": 10,
        "game": {
          "id": 1068, "name": "Super Mario Bros.",
          "genres": [{"id": 8, "name": "Platform"}],
          "cover": {"id": 7, "image_id": "co1x7d"}
        }
      },
      {
        "id": 102, "date_format": 2, "date": 599529600, "y": 1988, "m": 12,
        "game": {
          "id": 1068, "name": "Super Mario Bros.",
          "genres": [{"id": 8, "name": "Platform"}],
          "cover": {"id": 7, "image_id": "co1x7d"}
        }
      },
      {
        "id": 103, "date_format": 7,
        "game": {"id": 999999, "name": "Unannounced Game"}
      },
      {
        "id": 104, "date_format": 1, "date": 552096000, "y": 1987, "m": 7,
        "game": {
          "id": 1022, "name": "The Legend of Zelda",
          "genres": [{"id": 31, "name": "Adventure"}, {"id": 12, "name": "Role-playing (RPG)"}]
        }
      },
      {
        "id": 105, "date_format": 0, "date": 631152000, "y": 1990, "m": 1,
        "game": {"id": 5555, "name": "Cancelled Game", "game_status": 6}
      },
      {"id": 106, "date_format": 0, "date": 631152000, "y": 1990, "m": 1}
    ]
    """#

  static func makeFile(from json: String) throws -> PlatformFile {
    let rows = try JSONDecoder().decode([IGDBReleaseDate].self, from: Data(json.utf8))
    return PlatformFileBuilder.makePlatformFile(slug: "nes", releaseDates: rows)
  }

  @Test func mapsAResponseToAPlatformFile() throws {
    let expected = PlatformFile(
      slug: "nes",
      games: [
        GameEntry(
          igdbID: 1022,
          title: "The Legend of Zelda",
          usReleaseDate: ReleaseDate("1987-07"),
          genres: ["Adventure", "Role-playing (RPG)"],
          coverImageID: nil
        ),
        GameEntry(
          igdbID: 1068,
          title: "Super Mario Bros.",
          usReleaseDate: ReleaseDate("1985-10-18"),
          genres: ["Platform"],
          coverImageID: "co1x7d"
        ),
        GameEntry(
          igdbID: 999_999,
          title: "Unannounced Game",
          usReleaseDate: nil,
          genres: [],
          coverImageID: nil
        ),
      ])
    #expect(try Self.makeFile(from: Self.response) == expected)
  }

  @Test func keepsTheEarliestOfAGamesDates() {
    let game = IGDBGame(id: 1, name: "Game")
    let rows = [
      IGDBReleaseDate(id: 1, dateFormat: 7, game: game),
      IGDBReleaseDate(
        id: 2, dateFormat: 0, date: ReleaseDateIGDBTests.timestamp(2001, 5, 2), game: game
      ),
      IGDBReleaseDate(
        id: 3, dateFormat: 0, date: ReleaseDateIGDBTests.timestamp(2000, 9, 9), game: game
      ),
    ]
    let file = PlatformFileBuilder.makePlatformFile(slug: "x", releaseDates: rows)
    #expect(file.games.map(\.usReleaseDate) == [ReleaseDate("2000-09-09")])
  }

  @Test func outputIsByteStableWhateverTheRowOrder() throws {
    let rows = try JSONDecoder().decode([IGDBReleaseDate].self, from: Data(Self.response.utf8))
    let encoder = CatalogCoding.makeEncoder()
    let forward = try encoder.encode(
      PlatformFileBuilder.makePlatformFile(slug: "nes", releaseDates: rows))
    let reversed = try encoder.encode(
      PlatformFileBuilder.makePlatformFile(slug: "nes", releaseDates: rows.reversed())
    )
    #expect(forward == reversed)
  }

  @Test func queryFiltersToUSMainGames() {
    #expect(
      PlatformReleaseQuery.filter(platformID: 18)
        == "platform = 18 & release_region = (2,8) & game.game_type = (0,2,4,8,9,10,11)"
        + " & game.version_parent = null"
    )
    #expect(
      PlatformReleaseQuery.fields
        == "date_format,date,y,m,game.name,game.genres.name,game.cover.image_id,game.game_status"
    )
  }
}
