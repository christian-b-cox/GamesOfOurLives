import Foundation
import SwiftData
import Testing

@testable import GamesCore

struct UserStoreTests {
  let container: ModelContainer
  let context: ModelContext

  init() throws {
    container = try UserStore.makeInMemoryContainer()
    context = ModelContext(container)
  }

  // MARK: Local store

  @Test func localStoreKeepsItsDataInItsFolder() throws {
    let folder = URL.temporaryDirectory.appending(path: "UserStoreTests-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    do {
      let context = ModelContext(try UserStore.makeLocalContainer(directory: folder))
      context.insert(PlatformState(slug: "nes"))
      try context.save()
    }
    #expect(FileManager.default.fileExists(atPath: folder.appending(path: "User.store").path))

    let reopened = ModelContext(try UserStore.makeLocalContainer(directory: folder))
    #expect(try reopened.fetch(FetchDescriptor<PlatformState>()).map(\.slug) == ["nes"])
  }

  // MARK: CloudKit rules

  @Test func schemaHasEveryModel() {
    let names = Set(Schema(versionedSchema: UserSchemaV1.self).entities.map(\.name))
    #expect(names == ["PlayRecord", "CustomGame", "GameList", "ListEntry", "PlatformState"])
  }

  @Test func noAttributeIsUnique() {
    for entity in Schema(versionedSchema: UserSchemaV1.self).entities {
      for attribute in entity.attributes {
        #expect(!attribute.isUnique, "\(entity.name).\(attribute.name)")
      }
    }
  }

  @Test func everyAttributeIsOptionalOrDefaulted() {
    for entity in Schema(versionedSchema: UserSchemaV1.self).entities {
      for attribute in entity.attributes {
        #expect(
          attribute.isOptional || attribute.defaultValue != nil, "\(entity.name).\(attribute.name)")
      }
    }
  }

  @Test func everyRelationshipIsOptionalWithAnInverse() {
    for entity in Schema(versionedSchema: UserSchemaV1.self).entities {
      for relationship in entity.relationships {
        let name = "\(entity.name).\(relationship.name)"
        #expect(relationship.isOptional, "\(name)")
        #expect(relationship.inverseName != nil, "\(name)")
      }
    }
  }

  // MARK: PlayRecord

  @Test func playRecordRoundTrips() throws {
    let snapshot = GameSnapshot(
      title: "Cuphead", year: 2017, genres: ["Platform", "Shooter"], coverImageID: "co1x")
    context.insert(
      PlayRecord(gameKey: .igdb(9061), status: .beaten, platformSlug: "switch", snapshot: snapshot))
    try context.save()

    let record = try #require(
      try ModelContext(container).fetch(FetchDescriptor<PlayRecord>()).first)
    #expect(record.gameKey == "igdb:9061")
    #expect(record.status == .beaten)
    #expect(record.platformSlug == "switch")
    #expect(record.snapshot == snapshot)
  }

  @Test func unknownStatusSurvivesASave() throws {
    let record = PlayRecord(
      gameKey: .igdb(1), status: .played, snapshot: GameSnapshot(title: "Pong"))
    record.status = PlayStatus(rawValue: "abandoned")
    context.insert(record)
    record.status = record.status
    record.platformSlug = "arcade"
    try context.save()

    let fetched = try #require(
      try ModelContext(container).fetch(FetchDescriptor<PlayRecord>()).first)
    #expect(fetched.statusRawValue == "abandoned")
    #expect(fetched.status == .unknown("abandoned"))
  }

  @Test func predicatesMatchTheStatusString() throws {
    for (id, status) in zip(1..., [PlayStatus.wishlist, .backlog, .wishlist]) {
      context.insert(
        PlayRecord(gameKey: .igdb(id), status: status, snapshot: GameSnapshot(title: "\(id)")))
    }
    let wishlist = PlayStatus.wishlist.rawValue
    let descriptor = FetchDescriptor<PlayRecord>(
      predicate: #Predicate { $0.statusRawValue == wishlist })
    #expect(try context.fetchCount(descriptor) == 2)
  }

  // MARK: Lists

  @Test func rankOrderBreaksTiesByGameKeyLexically() throws {
    let list = GameList(name: "Top 100", sortOrder: 1)
    context.insert(list)
    for (id, position) in [(20, 1.0), (3, 1), (100, 0.5), (1, 2)] {
      let entry = ListEntry(
        gameKey: .igdb(id), position: position, snapshot: GameSnapshot(title: ""))
      entry.list = list
    }
    try context.save()

    let fetched = try context.fetch(FetchDescriptor<ListEntry>(sortBy: ListEntry.rankOrder))
    #expect(fetched.map(\.sortKey) == fetched.map(\.sortKey).sorted())
    // A localized comparison reads the digits as numbers and would put "igdb:3" first.
    #expect(fetched.map(\.gameKey) == ["igdb:100", "igdb:20", "igdb:3", "igdb:1"])
  }

  @Test func deletingAListDeletesItsEntries() throws {
    let list = GameList(name: "Top 100", sortOrder: 1)
    context.insert(list)
    let entry = ListEntry(gameKey: .igdb(1), position: 1, snapshot: GameSnapshot(title: "Pong"))
    entry.list = list
    try context.save()
    #expect(list.entries?.count == 1)

    context.delete(list)
    try context.save()
    #expect(try context.fetchCount(FetchDescriptor<ListEntry>()) == 0)
  }

  // MARK: Others

  @Test func customGameKeyUsesItsID() {
    let game = CustomGame(title: "Mystery Cabinet", platformSlug: "arcade")
    #expect(game.gameKey == .custom(game.id))
  }

  @Test func newModelsGetDistinctIDs() {
    #expect(GameList(name: "A", sortOrder: 1).id != GameList(name: "B", sortOrder: 2).id)
  }

  /// A dedupe will rely on copies of the same thing having different, permanent `id`s.
  @Test func copiesOfTheSameThingKeepDistinctIDs() throws {
    let snapshot = GameSnapshot(title: "Pong")
    let records = (0..<2).map { _ in
      PlayRecord(gameKey: .igdb(1), status: .played, snapshot: snapshot)
    }
    let entries = (0..<2).map { _ in
      ListEntry(gameKey: .igdb(1), position: 1, snapshot: snapshot)
    }
    let states = (0..<2).map { _ in PlatformState(slug: "nes") }
    for record in records { context.insert(record) }
    for entry in entries { context.insert(entry) }
    for state in states { context.insert(state) }
    try context.save()

    let saved = ModelContext(container)
    let recordIDs = Set(try saved.fetch(FetchDescriptor<PlayRecord>()).map(\.id))
    let entryIDs = Set(try saved.fetch(FetchDescriptor<ListEntry>()).map(\.id))
    let stateIDs = Set(try saved.fetch(FetchDescriptor<PlatformState>()).map(\.id))
    #expect(recordIDs.count == 2 && recordIDs == Set(records.map(\.id)))
    #expect(entryIDs.count == 2 && entryIDs == Set(entries.map(\.id)))
    #expect(stateIDs.count == 2 && stateIDs == Set(states.map(\.id)))
  }

  @Test func platformStateStartsUnopened() throws {
    context.insert(PlatformState(slug: "nes"))
    try context.save()
    let state = try #require(try context.fetch(FetchDescriptor<PlatformState>()).first)
    #expect(!state.isFavorite)
    #expect(state.lastOpenedAt == nil)
    #expect(state.lastReviewedGameKey == nil)
  }
}
