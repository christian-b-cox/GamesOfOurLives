import Foundation
import SwiftData

/// Opens the catalog store: the catalog's platforms, and the games of each platform opened so far.
///
/// It's a cache the catalog files can always rebuild, so it has no `VersionedSchema` and is never
/// migrated. Its file name carries `version` instead: a change to its models bumps it, and the app
/// deletes the old file and downloads the platforms again. A lightweight migration would open an
/// old store, but it would leave a new attribute at its default in every row, and since the files'
/// hashes haven't changed, nothing would ever fill it in.
///
/// It has its own `ModelContainer`. A container checks its migration plan against all its models,
/// so sharing the user store's would make every user-store migration fail, and a catalog store
/// that won't open would keep the user store from opening too.
public nonisolated enum CatalogStore {
  /// Bump on any change to the catalog models.
  public static let version = 2

  public static var models: [any PersistentModel.Type] {
    [CatalogIndexState.self, CatalogPlatform.self, CatalogGame.self]
  }

  /// Opens the store in `directory`, normally Caches, where the system may delete it to free space.
  /// It deletes stores left by other versions, and if this version's won't open, starts it afresh.
  public static func makeContainer(directory: URL) throws -> ModelContainer {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let fileName = "Catalog-v\(version).store"
    try deleteStores(in: directory, keeping: fileName)
    let configuration = ModelConfiguration(
      url: directory.appending(path: fileName), cloudKitDatabase: .none)
    do {
      return try ModelContainer(for: Schema(models), configurations: configuration)
    } catch {
      try deleteStores(in: directory, keeping: nil)
      return try ModelContainer(for: Schema(models), configurations: configuration)
    }
  }

  /// A store in memory, for tests and previews.
  public static func makeInMemoryContainer() throws -> ModelContainer {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    return try ModelContainer(for: Schema(models), configurations: configuration)
  }

  /// Deletes the catalog stores in `directory`, with SQLite's `-wal` and `-shm` files, but the one
  /// named `keptName`.
  private static func deleteStores(in directory: URL, keeping keptName: String?) throws {
    let fileManager = FileManager.default
    let names = try fileManager.contentsOfDirectory(atPath: directory.path(percentEncoded: false))
    for name in names where name.hasPrefix("Catalog-v") {
      if let keptName, name == keptName || name.hasPrefix(keptName + "-") { continue }
      try fileManager.removeItem(at: directory.appending(path: name))
    }
  }
}
