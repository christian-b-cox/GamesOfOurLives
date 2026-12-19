import CatalogFiles
import CryptoKit
import Foundation
import SwiftData

/// Writes catalog files to the catalog store, off the main thread.
///
/// It's a plain actor because a `@ModelActor` ran on the main thread here, even when it was made
/// off it, and a large import would have frozen the UI.
///
/// Each method makes all its changes in one save, which SwiftData commits as one transaction. If
/// anything fails, or the app is killed, the store keeps what it had before.
actor CatalogImporter {
  private let container: ModelContainer
  /// Lazy because `init` runs on the caller's thread, usually the main one. This way the context is
  /// made on first use, which is always inside one of the actor's methods.
  private lazy var modelContext = ModelContext(container)

  init(container: ModelContainer) {
    self.container = container
  }

  func indexState() throws -> (etag: String?, checkedAt: Date)? {
    try fetchIndexState().map { ($0.etag, $0.checkedAt) }
  }

  /// The published and imported hashes of a platform's games file, or nil if the index doesn't have
  /// the platform.
  func hashes(slug: String) throws -> (published: String?, imported: String?)? {
    try fetchPlatform(slug).map { ($0.contentHash, $0.importedHash) }
  }

  /// Records that the server says the index hasn't changed.
  func indexWasUnchanged(at date: Date) throws {
    try saveOrRollBack {
      try fetchIndexState()?.checkedAt = date
    }
  }

  /// Adds and updates platforms from an encoded `CatalogIndex`, and deletes the ones it no longer
  /// has, with their games.
  func importIndex(_ data: Data, etag: String?, at date: Date) throws {
    let index = try CatalogCoding.makeDecoder().decode(CatalogIndex.self, from: data)
    try saveOrRollBack {
      var old = Dictionary(
        uniqueKeysWithValues: try modelContext.fetch(FetchDescriptor<CatalogPlatform>())
          .map { ($0.slug, $0) })
      for entry in index.platforms {
        if let platform = old.removeValue(forKey: entry.slug) {
          platform.update(from: entry)
        } else {
          modelContext.insert(CatalogPlatform(entry))
        }
      }
      for platform in old.values {
        for game in try fetchGames(platform.slug) { modelContext.delete(game) }
        modelContext.delete(platform)
      }
      if let state = try fetchIndexState() {
        state.etag = etag
        state.checkedAt = date
      } else {
        modelContext.insert(CatalogIndexState(etag: etag, checkedAt: date))
      }
    }
  }

  /// Makes a platform's games match an encoded `PlatformFile`: adds new ones, updates those that
  /// changed, and deletes those the file no longer has.
  ///
  /// Deleting is safe because the user's records don't point at these rows. They have their own
  /// copy of the title, year, genres and cover.
  func importPlatform(slug: String, _ data: Data, at date: Date) throws {
    guard let platform = try fetchPlatform(slug) else { throw CatalogError.unknownPlatform(slug) }
    // The hash of these bytes, not the index's: the server can briefly serve files from different
    // deploys. Recording what was really imported means the next check sees any difference.
    let hash = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    guard hash != platform.importedHash else { return }
    let file = try CatalogCoding.makeDecoder().decode(PlatformFile.self, from: data)
    guard file.slug == slug else { throw CatalogError.wrongPlatform(file.slug) }

    try saveOrRollBack {
      var old = Dictionary(
        try fetchGames(slug).map { ($0.igdbID, $0) }, uniquingKeysWith: { first, _ in first })
      // Nothing else stops a game that's in the file twice from getting two rows.
      let entries = Dictionary(file.games.map { ($0.igdbID, $0) }, uniquingKeysWith: { $1 })
      for entry in entries.values {
        if let game = old.removeValue(forKey: entry.igdbID) {
          game.update(from: entry)
        } else {
          modelContext.insert(CatalogGame(entry, platformSlug: slug))
        }
      }
      for game in old.values { modelContext.delete(game) }
      platform.importedHash = hash
      platform.importedAt = date
    }
  }

  /// Rolls back on failure, so a later save can't include half of these changes.
  private func saveOrRollBack(_ changes: () throws -> Void) throws {
    do {
      try changes()
      try modelContext.save()
    } catch {
      modelContext.rollback()
      throw error
    }
  }

  private func fetchIndexState() throws -> CatalogIndexState? {
    try modelContext.fetch(FetchDescriptor<CatalogIndexState>()).first
  }

  private func fetchPlatform(_ slug: String) throws -> CatalogPlatform? {
    try modelContext.fetch(
      FetchDescriptor<CatalogPlatform>(predicate: #Predicate { $0.slug == slug })
    ).first
  }

  private func fetchGames(_ slug: String) throws -> [CatalogGame] {
    try modelContext.fetch(
      FetchDescriptor<CatalogGame>(predicate: #Predicate { $0.platformSlug == slug }))
  }
}
