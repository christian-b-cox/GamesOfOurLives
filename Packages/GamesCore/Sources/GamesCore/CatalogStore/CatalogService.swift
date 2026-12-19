import Foundation
import SwiftData

/// Keeps the catalog store and the search index up to date with the published catalog files.
///
/// Views read the store and `GameSearch`, never this, so whatever was imported before still shows
/// when a check or download fails. A failure is thrown and changes nothing, and the next call tries
/// again.
public actor CatalogService {
  /// Sends a request. Tests replace it with canned responses.
  public typealias Fetch = @Sendable (URLRequest) async throws -> (Data, URLResponse)

  /// The index is rebuilt daily at most, and checking it is a 2 KB request at worst.
  static let indexCheckInterval: TimeInterval = 60 * 60

  private let baseURL: URL
  private let fetch: Fetch
  private let now: @Sendable () -> Date
  private let importer: CatalogImporter
  private let search: GameSearch
  private let bundledIndex: SavedCatalogFile?
  private var indexCheck: Task<Void, any Error>?
  private var platformUpdates: [String: Task<Void, any Error>] = [:]

  /// `baseURL` is the folder that holds `index.json`, and `bundledFiles` the one in the app that
  /// holds the copy made when the app was built.
  public init(
    container: ModelContainer,
    search: GameSearch,
    bundledFiles: URL?,
    baseURL: URL,
    fetch: @escaping Fetch = CatalogService.urlSessionFetch(),
    now: @escaping @Sendable () -> Date = { .now }
  ) {
    importer = CatalogImporter(container: container)
    self.search = search
    bundledIndex = bundledFiles.map { SavedCatalogFile(name: "index", directory: $0) }
    self.baseURL = baseURL
    self.fetch = fetch
    self.now = now
  }

  /// Fetches through a session with no cache of its own. `URLCache` would answer for up to 10
  /// minutes without asking the server, and would keep a second copy of every file.
  public static func urlSessionFetch() -> Fetch {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.urlCache = nil
    let session = URLSession(configuration: configuration)
    return { try await session.data(for: $0) }
  }

  /// Checks for a newer index and search index, unless they were checked for within the last hour.
  /// `force` checks regardless, for pull-to-refresh. It downloads no platform's games: see
  /// `updatePlatform`.
  public func refreshIndex(force: Bool = false) async throws {
    if !force, try await wasIndexCheckedRecently() { return }
    // A second caller waits for the check in progress. The task isn't a child of either caller's,
    // so a view that goes away doesn't cancel it.
    if let indexCheck { return try await indexCheck.value }
    let task = Task { try await checkIndex() }
    indexCheck = task
    defer { indexCheck = nil }
    try await task.value
  }

  /// Downloads and imports a platform's games if the index lists a different file from the one last
  /// imported. Otherwise it makes no request.
  public func updatePlatform(_ slug: String) async throws {
    if let update = platformUpdates[slug] { return try await update.value }
    let task = Task { try await downloadIfChanged(slug) }
    platformUpdates[slug] = task
    defer { platformUpdates[slug] = nil }
    try await task.value
  }

  private func wasIndexCheckedRecently() async throws -> Bool {
    guard let state = try await importer.indexState() else { return false }
    // A negative age means the clock was set back, so it doesn't count as recent.
    return (0..<Self.indexCheckInterval).contains(now().timeIntervalSince(state.checkedAt))
  }

  private func checkIndex() async throws {
    if try await importer.indexState() == nil, let data = bundledIndex?.data {
      // The store is new, or the system deleted it. This shows the platforms at once, even offline.
      // A failure doesn't matter, since the download below replaces it. `distantPast`, because the
      // server hasn't been asked yet.
      try? await importer.importIndex(data, etag: bundledIndex?.etag, at: .distantPast)
    }
    let etag = try await importer.indexState()?.etag
    if let (data, etag) = try await get("index.json", etag: etag) {
      try await importer.importIndex(data, etag: etag, at: now())
    } else {
      try await importer.indexWasUnchanged(at: now())
    }
    // Last, so that a failure here doesn't keep the platforms from updating. The next check, in an
    // hour, tries again.
    if let (data, etag) = try await get("search-index.json", etag: await search.etag()) {
      try await search.replaceIndex(with: data, etag: etag)
    }
  }

  private func downloadIfChanged(_ slug: String) async throws {
    guard let hashes = try await importer.hashes(slug: slug) else {
      throw CatalogError.unknownPlatform(slug)
    }
    guard let published = hashes.published, published != hashes.imported else { return }
    guard let (data, _) = try await get("platforms/\(slug).json", etag: nil) else { return }
    try await importer.importPlatform(slug: slug, data, at: now())
  }

  /// Returns nil when the server says the file still matches `etag`.
  private func get(_ path: String, etag: String?) async throws -> (Data, etag: String?)? {
    var request = URLRequest(url: baseURL.appending(path: path))
    request.setValue(etag, forHTTPHeaderField: "If-None-Match")
    let (data, response) = try await fetch(request)
    let http = response as? HTTPURLResponse
    switch http?.statusCode {
    case 200: return (data, http?.value(forHTTPHeaderField: "ETag"))
    case 304 where etag != nil: return nil
    case let status: throw CatalogError.badResponse(status: status)
    }
  }
}
