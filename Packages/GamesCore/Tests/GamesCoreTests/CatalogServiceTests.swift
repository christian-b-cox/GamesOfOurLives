import CatalogFiles
import CryptoKit
import Foundation
import SwiftData
import Testing

@testable import GamesCore

/// Serves files by path with ETags, as Pages does, and records the requests.
private actor FakeServer {
  var files: [String: (data: Data, etag: String)] = [:]
  var status: Int?
  var isOffline = false
  private(set) var requests: [String] = []
  private(set) var searchRequests = 0

  func serve(_ path: String, _ data: Data, etag: String) { files[path] = (data, etag) }
  func setOffline(_ value: Bool) { isOffline = value }
  func setStatus(_ value: Int?) { status = value }

  func respond(to request: URLRequest) throws -> (Data, URLResponse) {
    let path = String(request.url!.path().dropFirst("/v1/".count))
    // The search index is requested with every index check, and has its own tests.
    if path == "search-index.json" { searchRequests += 1 } else { requests.append(path) }
    if isOffline { throw URLError(.notConnectedToInternet) }
    let file = files[path]
    var code = status ?? (file == nil ? 404 : 200)
    if code == 200, request.value(forHTTPHeaderField: "If-None-Match") == file?.etag { code = 304 }
    let response = HTTPURLResponse(
      url: request.url!, statusCode: code, httpVersion: nil,
      headerFields: file.map { ["ETag": $0.etag] })!
    return (code == 200 ? file!.data : Data(), response)
  }
}

private final nonisolated class Clock: @unchecked Sendable {
  private let lock = NSLock()
  private var date = Date(timeIntervalSince1970: 1_800_000_000)
  var now: Date { lock.withLock { date } }
  func advance(_ seconds: TimeInterval) { lock.withLock { date += seconds } }
}

struct CatalogServiceTests {
  private let container: ModelContainer
  private let server = FakeServer()
  private let clock = Clock()
  private let service: CatalogService

  private let search: GameSearch
  private let folder: TestFolder

  init() async throws {
    container = try CatalogStore.makeInMemoryContainer()
    folder = try TestFolder()
    search = GameSearch(directory: folder.caches, bundledFiles: folder.bundle)
    await server.serve("search-index.json", try searchIndex(["Served"]), etag: "s1")
    service = CatalogService(
      container: container, search: search, bundledFiles: folder.bundle,
      baseURL: URL(string: "https://example.com/v1/")!,
      fetch: { [server] in try await server.respond(to: $0) }, now: { [clock] in clock.now })
  }

  private func file(_ titles: [Int: String], slug: String = "nes") throws -> Data {
    let games = titles.sorted { $0.key < $1.key }.map {
      GameEntry(igdbID: $0.key, title: $0.value, usReleaseDate: nil, genres: [], coverImageID: nil)
    }
    return try CatalogCoding.makeEncoder().encode(PlatformFile(slug: slug, games: games))
  }

  private func serveIndex(_ files: [String: Data], etag: String) async throws {
    let platforms = files.sorted { $0.key < $1.key }.map { slug, data in
      PlatformEntry(
        igdbID: 1, slug: slug, name: slug, manufacturer: "", generation: nil, refresh: .daily,
        file: PlatformFileInfo(
          gameCount: 1,
          contentHash: SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined(),
          updatedAt: clock.now))
    }
    let index = try CatalogCoding.makeEncoder().encode(CatalogIndex(platforms: platforms))
    await server.serve("index.json", index, etag: etag)
  }

  /// Publishes a NES file and an index that lists it.
  private func publish(_ data: Data, etag: String) async throws {
    try await serveIndex(["nes": data], etag: etag)
    await server.serve("platforms/nes.json", data, etag: etag)
  }

  private func titles(_ slug: String = "nes") throws -> [String] {
    try ModelContext(container).fetch(
      FetchDescriptor<CatalogGame>(sortBy: [SortDescriptor(\.igdbID)])
    ).filter { $0.platformSlug == slug }.map(\.title)
  }

  private func platforms() throws -> [CatalogPlatform] {
    try ModelContext(container).fetch(
      FetchDescriptor<CatalogPlatform>(sortBy: [SortDescriptor(\.slug)]))
  }

  @Test func downloadsAPlatformOnce() async throws {
    try await publish(file([1: "A", 2: "B"]), etag: "1")
    try await service.refreshIndex()
    try await service.updatePlatform("nes")
    try await service.updatePlatform("nes")
    #expect(try titles() == ["A", "B"])
    #expect(try platforms().first?.importedAt == clock.now)
    #expect(await server.requests == ["index.json", "platforms/nes.json"])
  }

  @Test func deployThatChangesOnlyETagsDownloadsNoGames() async throws {
    let data = try file([1: "A"])
    try await publish(data, etag: "1")
    try await service.refreshIndex()
    try await service.updatePlatform("nes")
    try await publish(data, etag: "2")
    try await service.refreshIndex(force: true)
    try await service.updatePlatform("nes")
    #expect(await server.requests == ["index.json", "platforms/nes.json", "index.json"])
  }

  @Test func newFileAddsUpdatesAndDeletesGames() async throws {
    try await publish(file([1: "A", 2: "B", 3: "C"]), etag: "1")
    try await service.refreshIndex()
    try await service.updatePlatform("nes")
    try await publish(file([2: "B2", 3: "C", 4: "D"]), etag: "2")
    try await service.refreshIndex(force: true)
    try await service.updatePlatform("nes")
    #expect(try titles() == ["B2", "C", "D"])
  }

  @Test func importLeavesOtherPlatformsAlone() async throws {
    let (nes, snes) = (try file([1: "A"]), try file([1: "A on SNES"], slug: "snes"))
    try await serveIndex(["nes": nes, "snes": snes], etag: "1")
    await server.serve("platforms/nes.json", nes, etag: "1")
    await server.serve("platforms/snes.json", snes, etag: "1")
    try await service.refreshIndex()
    try await service.updatePlatform("snes")
    try await service.updatePlatform("nes")
    #expect(try titles("snes") == ["A on SNES"])
    #expect(try titles("nes") == ["A"])
  }

  @Test func platformGoneFromTheIndexIsDeletedWithItsGames() async throws {
    try await publish(file([1: "A"]), etag: "1")
    try await service.refreshIndex()
    try await service.updatePlatform("nes")
    try await serveIndex(["snes": file([:], slug: "snes")], etag: "2")
    try await service.refreshIndex(force: true)
    #expect(try platforms().map(\.slug) == ["snes"])
    #expect(try titles().isEmpty)
  }

  @Test func gameListedTwiceGetsOneRow() async throws {
    let game = GameEntry(
      igdbID: 1, title: "A", usReleaseDate: nil, genres: [], coverImageID: nil)
    let data = try CatalogCoding.makeEncoder().encode(
      PlatformFile(slug: "nes", games: [game, game]))
    try await publish(data, etag: "1")
    try await service.refreshIndex()
    try await service.updatePlatform("nes")
    #expect(try titles() == ["A"])
  }

  @Test func indexChecksAreThrottledUnlessForced() async throws {
    try await publish(file([:]), etag: "1")
    try await service.refreshIndex()
    try await service.refreshIndex()
    #expect(await server.requests.count == 1)
    try await service.refreshIndex(force: true)
    #expect(await server.requests.count == 2)
    clock.advance(CatalogService.indexCheckInterval - 1)
    try await service.refreshIndex()
    #expect(await server.requests.count == 2)  // The 304 counted as a check.
    clock.advance(1)
    try await service.refreshIndex()
    #expect(await server.requests.count == 3)
    clock.advance(-86_400)
    try await service.refreshIndex()
    #expect(await server.requests.count == 4)
  }

  @Test func unchangedIndexKeepsThePlatforms() async throws {
    try await publish(file([1: "A"]), etag: "1")
    try await service.refreshIndex()
    try await service.refreshIndex(force: true)
    #expect(try platforms().count == 1)
  }

  @Test func staleFileIsDownloadedAgainLater() async throws {
    let (old, new) = (try file([1: "Old"]), try file([1: "New"]))
    try await serveIndex(["nes": new], etag: "2")
    await server.serve("platforms/nes.json", old, etag: "1")
    try await service.refreshIndex()
    try await service.updatePlatform("nes")
    #expect(try titles() == ["Old"])
    await server.serve("platforms/nes.json", new, etag: "2")
    try await service.updatePlatform("nes")
    #expect(try titles() == ["New"])
  }

  @Test func offlineKeepsTheGamesAndRetries() async throws {
    try await publish(file([1: "A"]), etag: "1")
    try await service.refreshIndex()
    try await service.updatePlatform("nes")
    try await publish(file([1: "B"]), etag: "2")
    await server.setOffline(true)
    await #expect(throws: URLError.self) { try await service.refreshIndex(force: true) }
    try await service.updatePlatform("nes")  // Up to date with the index it has.
    await server.setOffline(false)
    try await service.refreshIndex(force: true)
    await server.setOffline(true)
    await #expect(throws: URLError.self) { try await service.updatePlatform("nes") }
    #expect(try titles() == ["A"])
    await server.setOffline(false)
    try await service.updatePlatform("nes")
    #expect(try titles() == ["B"])
  }

  @Test func failedCheckIsNotThrottled() async throws {
    try await publish(file([:]), etag: "1")
    await server.setStatus(503)
    await #expect(throws: CatalogError.badResponse(status: 503)) {
      try await service.refreshIndex()
    }
    await server.setStatus(nil)
    try await service.refreshIndex()
    #expect(try platforms().count == 1)
  }

  @Test func unreadableOrWrongFileChangesNothing() async throws {
    try await publish(file([1: "A"]), etag: "1")
    try await service.refreshIndex()
    try await service.updatePlatform("nes")
    try await publish(Data("<html>".utf8), etag: "2")
    try await service.refreshIndex(force: true)
    await #expect(throws: DecodingError.self) { try await service.updatePlatform("nes") }
    try await publish(file([2: "B"], slug: "snes"), etag: "3")
    try await service.refreshIndex(force: true)
    await #expect(throws: CatalogError.wrongPlatform("snes")) {
      try await service.updatePlatform("nes")
    }
    #expect(try titles() == ["A"])
  }

  @Test func simultaneousCallsShareOneDownload() async throws {
    try await publish(file([1: "A"]), etag: "1")
    try await service.refreshIndex()
    async let first: Void = service.updatePlatform("nes")
    async let second: Void = service.updatePlatform("nes")
    _ = try await (first, second)
    #expect(await server.requests == ["index.json", "platforms/nes.json"])
  }

  @Test func unknownPlatformThrows() async throws {
    await #expect(throws: CatalogError.unknownPlatform("nes")) {
      try await service.updatePlatform("nes")
    }
  }

  @Test func offlineFirstLaunchShowsTheBundledPlatforms() async throws {
    let platform = PlatformEntry(
      igdbID: 1, slug: "nes", name: "NES", manufacturer: "", generation: nil, refresh: .daily,
      file: nil)
    let index = try CatalogCoding.makeEncoder().encode(CatalogIndex(platforms: [platform]))
    try folder.bundle(index, name: "index", etag: "1\n")
    await server.setOffline(true)
    await #expect(throws: URLError.self) { try await service.refreshIndex() }
    #expect(try platforms().map(\.slug) == ["nes"])
    // Not throttled, and the bundled ETag is sent, so the unchanged index isn't downloaded again.
    await server.setOffline(false)
    await server.serve("index.json", Data("not read, since the ETag matches".utf8), etag: "1")
    try await service.refreshIndex()
    #expect(await server.requests == ["index.json", "index.json"])
    #expect(try platforms().map(\.slug) == ["nes"])
  }

  @Test func unreadableBundledIndexIsIgnored() async throws {
    try folder.bundle(Data("<html>".utf8), name: "index", etag: "1")
    try await publish(file([:]), etag: "2")
    try await service.refreshIndex()
    #expect(try platforms().map(\.slug) == ["nes"])
  }

  @Test func downloadedSearchIndexReplacesTheBundledOne() async throws {
    try folder.bundle(try searchIndex(["Bundled"]), name: "search-index", etag: "s0")
    try await publish(file([:]), etag: "1")
    #expect(try await search.games(matching: "bundled").count == 1)
    try await service.refreshIndex()
    #expect(try await search.games(matching: "bundled").isEmpty)
    #expect(try await search.games(matching: "served").count == 1)
    #expect(await search.etag() == "s1")
  }

  @Test func failedSearchIndexStillUpdatesPlatforms() async throws {
    try await publish(file([:]), etag: "1")
    await server.serve("search-index.json", Data("<html>".utf8), etag: "s2")
    await #expect(throws: DecodingError.self) { try await service.refreshIndex() }
    #expect(try platforms().count == 1)
    #expect(await search.etag() == nil)
  }
}
