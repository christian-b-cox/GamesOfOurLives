import Foundation
import Testing

@testable import GamesCore

struct TitleQueryTests {
  @Test(arguments: [
    ("zelda", "The Legend of Zelda", TitleQuery.Match.words),
    ("zelda legend", "The Legend of Zelda", .words),
    ("the leg", "The Legend of Zelda", .start),
    ("DOOM", "Doom", .exact),
    ("pokemon", "Pokémon", .exact),
    ("assassins creed", "Assassin\u{2019}s Creed", .exact),
    ("spiderman", "Spider-Man", .exact),
    ("spiderman", "Marvel\u{27}s Spider-Man 2", .words),
    ("spiderm", "Spider-Man", .start),
    ("pac man", "Pacman", .exact),
    ("sonic and knuckles", "Sonic & Knuckles", .exact),
    ("final fantasy 7", "Final Fantasy VII", .exact),
    ("final fantasy 7", "Final Fantasy VII Remake", .start),
    ("rocky iii", "Rocky 3", .exact),
    ("mega man x", "Mega Man X", .exact),
  ])
  func matches(query: String, title: String, expected: TitleQuery.Match) throws {
    #expect(try #require(TitleQuery(query)).match(FoldedTitle(title)) == expected)
  }

  @Test(arguments: [
    ("elda", "The Legend of Zelda"), ("zelda mario", "The Legend of Zelda"),
    ("spidermans", "Spider-Man"), ("7", "Xenoblade"), ("final fantasy 7", "Final Fantasy VIII"),
  ])
  func doesNotMatch(query: String, title: String) throws {
    #expect(try #require(TitleQuery(query)).match(FoldedTitle(title)) == nil)
  }

  @Test(arguments: [
    (2, "II"), (4, "IV"), (9, "IX"), (10, "X"), (14, "XIV"), (19, "XIX"), (20, "XX"),
  ])
  func numbersMatchRomanNumeralsBothWays(number: Int, roman: String) throws {
    let (digits, numeral) = ("Game \(number)", "Game \(roman)")
    #expect(try #require(TitleQuery(digits)).match(FoldedTitle(numeral)) == .exact)
    #expect(try #require(TitleQuery(numeral)).match(FoldedTitle(digits)) == .exact)
  }

  @Test func numeralsAboveTwentyAreWords() throws {
    #expect(try #require(TitleQuery("30")).match(FoldedTitle("BMX XXX")) == nil)
    #expect(try #require(TitleQuery("xxx")).match(FoldedTitle("BMX XXX")) == .words)
  }

  @Test(arguments: ["", "  ", "-", "\u{27}"]) func nothingToSearchFor(text: String) {
    #expect(TitleQuery(text) == nil)
  }
}

struct GameSearchTests {
  private let folder: TestFolder
  private let search: GameSearch

  init() throws {
    folder = try TestFolder()
    search = GameSearch(directory: folder.caches, bundledFiles: folder.bundle)
  }

  private func titles(_ query: String, limit: Int = 50) async throws -> [String] {
    try await search.games(matching: query, limit: limit).map(\.title)
  }

  @Test func ranksExactThenPopularWithAHeadStartForTheBeginning() async throws {
    let popularity = ["Super Halo": 60, "Halo 2": 55, "Halo 3": 40, "My Halo": 70]
    let all = ["Super Halo", "Halo 3", "Halo 4", "Halo 5", "Halo 2", "My Halo", "Halo"]
    try folder.bundle(searchIndex(all, popularity: popularity), name: "search-index", etag: "1")
    #expect(
      try await titles("halo")
        == ["Halo", "My Halo", "Halo 2", "Super Halo", "Halo 3", "Halo 4", "Halo 5"])
    #expect(try await titles("halo", limit: 2) == ["Halo", "My Halo"])
  }

  @Test func downloadedIndexOutlivesTheApp() async throws {
    try folder.bundle(searchIndex(["Old"]), name: "search-index", etag: "1")
    try await search.replaceIndex(with: searchIndex(["New"]), etag: "2")
    let relaunched = GameSearch(directory: folder.caches, bundledFiles: folder.bundle)
    #expect(await relaunched.etag() == "2")
    #expect(try await relaunched.games(matching: "new").count == 1)
  }

  @Test func unreadableDownloadFallsBackToTheBundle() async throws {
    try folder.bundle(searchIndex(["Old"]), name: "search-index", etag: "1")
    try Data("{}".utf8).write(to: folder.caches.appending(path: "search-index.json"))
    try Data("2".utf8).write(to: folder.caches.appending(path: "search-index.etag"))
    #expect(try await titles("old") == ["Old"])
    #expect(await search.etag() == "1")
  }

  @Test func badReplacementKeepsTheOldIndex() async throws {
    try await search.replaceIndex(with: searchIndex(["Good"]), etag: "1")
    await #expect(throws: DecodingError.self) {
      try await search.replaceIndex(with: Data("<html>".utf8), etag: "2")
    }
    #expect(try await titles("good") == ["Good"])
    #expect(await search.etag() == "1")
  }

  @Test func withoutAnyIndexFindsNothingUntilADownload() async throws {
    #expect(try await titles("new").isEmpty)
    #expect(await search.etag() == nil)
    try await search.replaceIndex(with: searchIndex(["New"]), etag: nil)
    #expect(try await titles("new") == ["New"])
    #expect(await search.etag() == nil)
  }

  @Test func cancelledSearchStops() async throws {
    let task = Task { [search] in
      withUnsafeCurrentTask { $0?.cancel() }
      return try await search.games(matching: "new")
    }
    await #expect(throws: CancellationError.self) { try await task.value }
  }
}
