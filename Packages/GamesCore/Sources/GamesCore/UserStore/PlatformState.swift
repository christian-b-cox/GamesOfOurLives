import Foundation
import SwiftData

extension UserSchemaV1 {
  /// The user's state for one catalog platform. It's created when the platform is first opened or
  /// favorited, and drives the Favorites and In Progress sections and the Continue card.
  @Model public final nonisolated class PlatformState {
    /// Tells copies of the same state apart. Two devices can each create one before they sync, and
    /// a later dedupe keeps the copy with the lowest `id`, which is the same on every device.
    public private(set) var id: UUID = UUID()
    /// The platform's catalog slug.
    public var slug: String = ""
    public var isFavorite: Bool = false
    /// The platform's place among the favorites, as a fractional position like a list entry's.
    public var favoriteOrder: Double = 0
    /// A `GameKey`'s raw value: where Continue picks up.
    public var lastReviewedGameKey: String?
    /// Nil if the platform was favorited but never opened.
    public var lastOpenedAt: Date?

    public init(slug: String) {
      self.slug = slug
    }
  }
}
