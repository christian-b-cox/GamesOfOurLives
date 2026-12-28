import Foundation
import SwiftData
import Testing

@testable import GamesCore

struct FavoritePlatformsTests {
  let context: ModelContext

  init() throws {
    context = ModelContext(try UserStore.makeInMemoryContainer())
  }

  private func states() throws -> [PlatformState] {
    try context.fetch(FetchDescriptor<PlatformState>())
  }

  private func slugs() throws -> [String] {
    FavoritePlatforms.slugs(in: try states())
  }

  private func favorite(_ slugs: String...) throws {
    for slug in slugs { try FavoritePlatforms.setFavorite(true, slug: slug, in: context) }
  }

  private func insertFavorite(_ slug: String, order: Double) {
    let state = PlatformState(slug: slug)
    state.isFavorite = true
    state.favoriteOrder = order
    context.insert(state)
  }

  @Test func newFavoritesGoLast() throws {
    try favorite("snes", "nes", "ps1")
    #expect(try slugs() == ["snes", "nes", "ps1"])
    #expect(!context.hasChanges)
  }

  @Test func favoritingTwiceChangesNothing() throws {
    try favorite("nes", "snes", "nes")
    #expect(try slugs() == ["nes", "snes"])
    #expect(try states().count == 2)
  }

  @Test func unfavoritingKeepsTheState() throws {
    try favorite("nes")
    let date = Date(timeIntervalSince1970: 0)
    try #require(try states().first).lastOpenedAt = date
    try FavoritePlatforms.setFavorite(false, slug: "nes", in: context)
    #expect(try slugs().isEmpty)
    #expect(try states().map(\.lastOpenedAt) == [date])
  }

  @Test func refavoritingReusesTheStateAndGoesLast() throws {
    try favorite("nes", "snes")
    try FavoritePlatforms.setFavorite(false, slug: "nes", in: context)
    try favorite("nes")
    #expect(try slugs() == ["snes", "nes"])
    #expect(try states().count == 2)
  }

  @Test func moves() throws {
    try favorite("a", "b", "c")
    try FavoritePlatforms.move("c", before: "a", in: context)
    #expect(try slugs() == ["c", "a", "b"])
    try FavoritePlatforms.move("c", before: "b", in: context)
    #expect(try slugs() == ["a", "c", "b"])
    try FavoritePlatforms.move("a", before: nil, in: context)
    #expect(try slugs() == ["c", "b", "a"])
  }

  @Test func aMoveWritesOneState() throws {
    try favorite("a", "b", "c")
    let before = Dictionary(uniqueKeysWithValues: try states().map { ($0.slug, $0.favoriteOrder) })
    try FavoritePlatforms.move("c", before: "b", in: context)
    let changed = try states().filter { $0.favoriteOrder != before[$0.slug] }
    #expect(changed.map(\.slug) == ["c"])
  }

  @Test func movingAnUnknownPlatformChangesNothing() throws {
    try favorite("a", "b")
    try FavoritePlatforms.move("z", before: "a", in: context)
    #expect(try slugs() == ["a", "b"])
  }

  @Test func tiesAreOrderedBySlugAndCanBeMovedApart() throws {
    insertFavorite("b", order: 1)
    insertFavorite("a", order: 1)
    insertFavorite("c", order: 2)
    #expect(try slugs() == ["a", "b", "c"])
    try FavoritePlatforms.move("c", before: "b", in: context)
    #expect(try slugs() == ["a", "c", "b"])
  }
}
