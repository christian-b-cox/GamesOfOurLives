import Foundation
import SwiftData

extension UserSchemaV1 {
  /// A ranked list the user made, such as a Top 100. Its order is in its entries' positions.
  @Model public final nonisolated class GameList {
    /// Identifies the list in a backup, where `persistentModelID` doesn't carry over.
    public var id: UUID = UUID()
    public var name: String = ""
    /// An SF Symbol name.
    public var iconName: String = "list.number"
    /// A color name from the app's fixed palette.
    public var colorName: String = "blue"
    /// The most games the list can hold, or nil for no limit.
    public var cap: Int?
    /// Platform slugs that limit the Library tab of the add-games sheet. Empty means any platform.
    public var scopePlatforms: [String] = []
    /// Genres that limit the Library tab of the add-games sheet. Empty means any genre.
    public var scopeGenres: [String] = []
    /// The list's place among the user's lists, as a fractional position like a list entry's.
    public var sortOrder: Double = 0
    /// Whether games added to the list wait to be ranked head-to-head.
    public var usesHeadToHead: Bool = false
    /// In no order: sort them with `ListEntry.rankOrder`. Optional, as CloudKit requires of every
    /// relationship. Deleting a list deletes its entries.
    @Relationship(deleteRule: .cascade, inverse: \ListEntry.list)
    public var entries: [ListEntry]? = []

    public init(name: String, sortOrder: Double) {
      self.name = name
      self.sortOrder = sortOrder
    }
  }
}
