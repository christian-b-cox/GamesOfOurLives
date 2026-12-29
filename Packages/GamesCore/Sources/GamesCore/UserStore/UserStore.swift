import Foundation
import SwiftData

/// Opens the user store: everything the user made, synced with their CloudKit private database.
public nonisolated enum UserStore {
  /// Opens `User.store` in Application Support, synced with the CloudKit container whose
  /// identifier is `cloudKitContainerID`, such as `iCloud.com.example.app`.
  public static func makeContainer(cloudKitContainerID: String) throws -> ModelContainer {
    let configuration = ModelConfiguration(
      "User", schema: schema, cloudKitDatabase: .private(cloudKitContainerID))
    return try ModelContainer(
      for: schema, migrationPlan: UserMigrationPlan.self, configurations: configuration)
  }

  /// Opens `User.store` in `directory`, creating the folder if needed, with no sync. For UI tests,
  /// whose data has to survive a relaunch.
  public static func makeLocalContainer(directory: URL) throws -> ModelContainer {
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let configuration = ModelConfiguration(
      schema: schema, url: directory.appending(path: "User.store"), cloudKitDatabase: .none)
    return try ModelContainer(
      for: schema, migrationPlan: UserMigrationPlan.self, configurations: configuration)
  }

  /// A store in memory with no sync, for tests and previews.
  public static func makeInMemoryContainer() throws -> ModelContainer {
    let configuration = ModelConfiguration(
      schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    return try ModelContainer(
      for: schema, migrationPlan: UserMigrationPlan.self, configurations: configuration)
  }

  /// The current version's schema. Move it to each new version.
  private static var schema: Schema {
    Schema(versionedSchema: UserSchemaV1.self)
  }
}
