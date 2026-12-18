import SwiftData

/// Every version of the user store's schema, oldest first, and the steps between them.
///
/// There's only V1 so far. Once the CloudKit schema is deployed to production, record types and
/// fields can be added but never removed or changed, so every later step must be a lightweight
/// one that only adds models or optional (or defaulted) attributes.
public nonisolated enum UserMigrationPlan: SchemaMigrationPlan {
  public static var schemas: [any VersionedSchema.Type] {
    [UserSchemaV1.self]
  }

  public static var stages: [MigrationStage] {
    []
  }
}
