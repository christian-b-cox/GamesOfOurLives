import Foundation
import SwiftData

/// Reads and changes the user's favorite platforms, which are `PlatformState`s with `isFavorite`.
public nonisolated enum FavoritePlatforms {
  /// The favorites' slugs, in the user's order.
  public static func slugs(in states: [PlatformState]) -> [String] {
    ordered(states).map(\.slug)
  }

  /// Adds a platform after the other favorites, or removes it from them.
  ///
  /// Removing only sets `isFavorite` to false. The state isn't deleted, because it also records
  /// when the platform was last opened.
  public static func setFavorite(
    _ isFavorite: Bool, slug: String, in context: ModelContext
  ) throws {
    let states = try context.fetch(FetchDescriptor<PlatformState>())
    let existing = states.first { $0.slug == slug }
    guard existing?.isFavorite ?? false != isFavorite else { return }

    let state = existing ?? PlatformState(slug: slug)
    if existing == nil { context.insert(state) }
    if isFavorite { state.favoriteOrder = (ordered(states).last?.favoriteOrder ?? 0) + 1 }
    state.isFavorite = isFavorite
    try saveOrRollBack(context)
  }

  /// Moves a favorite to just before another one, or to the end if `target` is nil.
  ///
  /// It's given slugs, not offsets, because the screen can be missing a favorite: one whose
  /// platform isn't in this device's catalog.
  public static func move(_ slug: String, before target: String?, in context: ModelContext) throws {
    let favorites = ordered(try context.fetch(FetchDescriptor<PlatformState>()))
    guard let source = favorites.firstIndex(where: { $0.slug == slug }) else { return }
    let destination = favorites.firstIndex { $0.slug == target } ?? favorites.count
    let changes = Ranking.move(favorites.map(\.favoriteOrder), from: [source], to: destination)
    for (index, position) in changes { favorites[index].favoriteOrder = position }
    try saveOrRollBack(context)
  }

  /// The favorites in order. Two in the same place are ordered by slug, the same on every device.
  private static func ordered(_ states: [PlatformState]) -> [PlatformState] {
    states.filter(\.isFavorite)
      .sorted { ($0.favoriteOrder, $0.slug) < ($1.favoriteOrder, $1.slug) }
  }

  /// Rolls back on failure, so a later save can't include a change the user was told had failed.
  private static func saveOrRollBack(_ context: ModelContext) throws {
    do {
      try context.save()
    } catch {
      context.rollback()
      throw error
    }
  }
}
