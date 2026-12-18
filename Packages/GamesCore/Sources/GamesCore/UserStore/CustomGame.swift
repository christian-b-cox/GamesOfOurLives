import Foundation
import SwiftData

extension UserSchemaV1 {
  /// A game the user added by hand because the catalog doesn't have it. It gets a `PlayRecord` and
  /// goes on lists like any other game, under the key `custom:<id>`.
  @Model public final nonisolated class CustomGame {
    public var id: UUID = UUID()
    public var title: String = ""
    /// The platform's catalog slug, such as `arcade`.
    public var platformSlug: String = ""
    public var year: Int?
    public var notes: String = ""

    public init(title: String, platformSlug: String, year: Int? = nil, notes: String = "") {
      self.title = title
      self.platformSlug = platformSlug
      self.year = year
      self.notes = notes
    }

    public var gameKey: GameKey {
      .custom(id)
    }
  }
}
