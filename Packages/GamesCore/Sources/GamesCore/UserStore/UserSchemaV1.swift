import SwiftData

/// The user store's first schema. The store syncs with the CloudKit private database.
///
/// The models are nested in this enum, and the rest of the app uses them through the typealiases
/// below. When a later version changes a model, it gets a new enum (`UserSchemaV2`) with the new
/// definition, the typealias moves to it, and this enum keeps the old one unchanged, so
/// `UserMigrationPlan` can still open a store saved with V1.
///
/// CloudKit's rules apply to every model: no `.unique` attributes, every attribute optional or
/// defaulted, and every relationship optional with an inverse. `UserStoreTests` checks them.
public nonisolated enum UserSchemaV1: VersionedSchema {
  public static let versionIdentifier = Schema.Version(1, 0, 0)

  public static var models: [any PersistentModel.Type] {
    [PlayRecord.self, CustomGame.self, GameList.self, ListEntry.self, PlatformState.self]
  }
}

public typealias PlayRecord = UserSchemaV1.PlayRecord
public typealias CustomGame = UserSchemaV1.CustomGame
public typealias GameList = UserSchemaV1.GameList
public typealias ListEntry = UserSchemaV1.ListEntry
public typealias PlatformState = UserSchemaV1.PlatformState
