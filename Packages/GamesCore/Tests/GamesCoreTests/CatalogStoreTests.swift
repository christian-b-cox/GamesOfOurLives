import CatalogFiles
import Foundation
import SwiftData
import Testing

@testable import GamesCore

struct CatalogStoreTests {
  let container: ModelContainer
  let context: ModelContext

  init() throws {
    container = try CatalogStore.makeInMemoryContainer()
    context = ModelContext(container)
  }

  func game(_ id: Int, _ title: String = "Game", date: String? = nil) -> GameEntry {
    GameEntry(
      igdbID: id, title: title, usReleaseDate: date.flatMap { ReleaseDate($0) },
      genres: ["Platform"], coverImageID: "co\(id)", popularity: 30)
  }

  // MARK: Models

  @Test func insertingAGameAgainUpdatesIt() throws {
    context.insert(CatalogGame(game(1, "Old Title"), platformSlug: "nes"))
    try context.save()
    context.insert(CatalogGame(game(1, "New Title"), platformSlug: "nes"))
    context.insert(CatalogGame(game(1, "Other Platform"), platformSlug: "snes"))
    try context.save()

    let games = try ModelContext(container).fetch(
      FetchDescriptor<CatalogGame>(sortBy: [SortDescriptor(\.platformSlug)]))
    #expect(games.map(\.title) == ["New Title", "Other Platform"])
  }

  @Test func insertingAPlatformAgainUpdatesIt() throws {
    let file = PlatformFileInfo(gameCount: 895, contentHash: "abc", updatedAt: .now)
    let entry = PlatformEntry(
      igdbID: 18, slug: "nes", name: "NES", manufacturer: "Nintendo", generation: 3,
      refresh: .monthly, file: nil)
    context.insert(CatalogPlatform(entry))
    try context.save()
    var updated = entry
    updated.file = file
    context.insert(CatalogPlatform(updated))
    try context.save()

    let platforms = try ModelContext(container).fetch(FetchDescriptor<CatalogPlatform>())
    #expect(platforms.count == 1)
    #expect(platforms.first?.gameCount == 895)
    #expect(platforms.first?.contentHash == "abc")
    #expect(platforms.first?.refresh == .monthly)
  }

  @Test func releaseDateRoundTrips() throws {
    context.insert(CatalogGame(game(1, date: "2027-03"), platformSlug: "ps5"))
    context.insert(CatalogGame(game(2), platformSlug: "ps5"))
    try context.save()

    let games = try ModelContext(container).fetch(
      FetchDescriptor<CatalogGame>(sortBy: [SortDescriptor(\.igdbID)]))
    #expect(games.map(\.usReleaseDate) == [ReleaseDate(year: 2027, month: 3), nil])
    #expect(games.first?.usReleaseDateText == "2027-03")
  }

  @Test func releaseDateTextSortsLikeReleaseDate() throws {
    let dates = ["2027-01-01", "2026-12-31", "2027", "2027-01", "1985-10"]
    for (id, date) in zip(1..., dates) {
      context.insert(CatalogGame(game(id, date: date), platformSlug: "nes"))
    }
    try context.save()

    let sorted = try context.fetch(
      FetchDescriptor<CatalogGame>(
        sortBy: [SortDescriptor(\.usReleaseDateText, comparator: .lexical)]))
    let expected = dates.compactMap { ReleaseDate($0) }.sorted().map(\.description)
    #expect(sorted.compactMap(\.usReleaseDateText) == expected)
  }

  @Test func gameKeyAndSnapshotComeFromTheEntry() {
    let catalogGame = CatalogGame(game(9061, "Cuphead", date: "2017-09-29"), platformSlug: "xone")
    #expect(catalogGame.gameKey == .igdb(9061))
    #expect(
      catalogGame.snapshot
        == GameSnapshot(
          title: "Cuphead", year: 2017, genres: ["Platform"], coverImageID: "co9061"))
  }

  // MARK: Store files

  /// A new, empty folder for one test's store files.
  func makeDirectory() throws -> URL {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return directory
  }

  func fileNames(in directory: URL) throws -> Set<String> {
    Set(try FileManager.default.contentsOfDirectory(atPath: directory.path(percentEncoded: false)))
  }

  @Test func storeKeepsItsDataAcrossOpens() throws {
    let directory = try makeDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }

    let first = ModelContext(try CatalogStore.makeContainer(directory: directory))
    first.insert(CatalogGame(game(1), platformSlug: "nes"))
    try first.save()

    let second = ModelContext(try CatalogStore.makeContainer(directory: directory))
    #expect(try second.fetchCount(FetchDescriptor<CatalogGame>()) == 1)
  }

  @Test func openingDeletesOtherVersionsStores() throws {
    let directory = try makeDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let current = "Catalog-v\(CatalogStore.version).store"
    // `v10` starts with `v1`'s name, so it checks the match is exact.
    let others = [
      "Catalog-v0.store", "Catalog-v0.store-wal", "Catalog-v\(CatalogStore.version)0.store",
    ]
    for name in others + ["Unrelated.store"] {
      try Data().write(to: directory.appending(path: name))
    }

    _ = try CatalogStore.makeContainer(directory: directory)

    let names = try fileNames(in: directory)
    #expect(names.contains(current))
    #expect(names.contains("Unrelated.store"))
    #expect(names.isDisjoint(with: others))
  }

  @Test func unreadableStoreIsRebuilt() throws {
    let directory = try makeDirectory()
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appending(path: "Catalog-v\(CatalogStore.version).store")
    try Data(repeating: 0xAB, count: 8192).write(to: url)

    let context = ModelContext(try CatalogStore.makeContainer(directory: directory))
    context.insert(CatalogGame(game(1), platformSlug: "nes"))
    try context.save()
    #expect(try context.fetchCount(FetchDescriptor<CatalogGame>()) == 1)
  }
}
