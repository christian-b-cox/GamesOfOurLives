import CatalogFiles
import Testing

@testable import CatalogBuilder

struct BuildReportTests {
  static let file = PlatformFile(
    slug: "nes",
    games: [
      CatalogAssemblerTests.game(1, "A", "1985", popularity: 50),
      CatalogAssemblerTests.game(2, "B", nil, popularity: 40),
      CatalogAssemblerTests.game(3, "C", "1990"),
      CatalogAssemblerTests.game(4, "D", "1991"),
    ]
  )

  @Test func describesAFirstBuild() throws {
    let encoded = try EncodedPlatformFile(Self.file)
    #expect(
      BuildReport.line(for: encoded, previous: nil)
        == "nes: 4 games (1 undated), \(encoded.data.count) bytes, Played score on 50%"
    )
  }

  @Test func countsChangedScores() throws {
    var previous = Self.file
    previous.games[0].popularity = 49
    previous.games.removeLast()
    let encoded = try EncodedPlatformFile(Self.file)
    #expect(
      BuildReport.line(for: encoded, previous: previous).hasSuffix(", 1 scores changed")
    )
  }
}
