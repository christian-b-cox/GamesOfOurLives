import GamesCore
import SwiftData
import SwiftUI

/// The favorites as cards, then every platform by manufacturer.
struct PlatformsTab: View {
  @Environment(PlatformsObserver.self) private var platformsObserver
  @Query(filter: #Predicate<PlatformState> { $0.isFavorite })
  private var favoriteStates: [PlatformState]
  @Environment(\.modelContext) private var modelContext
  @State private var editor = FavoritesEditor()
  @State private var path: [String] = []
  @State private var editMode = EditMode.inactive

  var body: some View {
    let platforms = Array(platformsObserver.results)
    let bySlug = Dictionary(uniqueKeysWithValues: platforms.map { ($0.slug, $0) })
    let favoriteSlugs = FavoritePlatforms.slugs(in: favoriteStates)
    let favorites = favoriteSlugs.compactMap { bySlug[$0] }

    NavigationStack(path: $path) {
      List {
        Section("Favorites") {
          if favorites.isEmpty {
            Text("Swipe or touch and hold a platform to add it here.")
              .foregroundStyle(.secondary)
          } else if editMode.isEditing {
            // Rows, because a grid's cards can't be dragged inside a List.
            ForEach(favorites, id: \.slug) { Text($0.name) }
              .onMove { move(favorites.map(\.slug), from: $0, to: $1) }
              .onDelete { remove(favorites.map(\.slug), at: $0) }
          } else {
            FavoriteGrid(
              platforms: favorites,
              open: { path.append($0) },
              remove: { editor.setFavorite(false, $0, in: modelContext) })
          }
        }
        PlatformSections(platforms: platforms, favoriteSlugs: favoriteSlugs, editor: editor)
      }
      .animation(.default, value: favoriteSlugs)
      .navigationTitle("Platforms")
      .toolbar {
        if favorites.count > 1 || editMode.isEditing {
          ToolbarItem { EditButton() }
          ToolbarSpacer(.fixed)
        }
        ToolbarItem { SettingsButton() }
      }
      .environment(\.editMode, $editMode)
      .platformDestination(in: platforms)
      .favoritesAlert(editor)
    }
  }

  /// `destination` is an offset in `slugs` as it was before the move.
  private func move(_ slugs: [String], from source: IndexSet, to destination: Int) {
    guard let index = source.first else { return }
    let target = destination < slugs.count ? slugs[destination] : nil
    editor.move(slugs[index], before: target, in: modelContext)
  }

  private func remove(_ slugs: [String], at offsets: IndexSet) {
    for index in offsets { editor.setFavorite(false, slugs[index], in: modelContext) }
    if offsets.count == slugs.count { editMode = .inactive }
  }
}
