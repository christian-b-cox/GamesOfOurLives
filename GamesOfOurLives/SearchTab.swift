import GamesCore
import SwiftData
import SwiftUI

/// Searches the platforms. Games and lists join them once there are screens to open them in.
struct SearchTab: View {
  @Environment(PlatformsObserver.self) private var platformsObserver
  @Query(filter: #Predicate<PlatformState> { $0.isFavorite })
  private var favoriteStates: [PlatformState]
  @State private var editor = FavoritesEditor()
  @State private var searchText = ""

  var body: some View {
    let platforms = Array(platformsObserver.results)
    let isSearching = !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    let matches = isSearching ? platforms.filter { $0.matches(searchText) } : []
    let favoriteSlugs = FavoritePlatforms.slugs(in: favoriteStates)

    NavigationStack {
      List {
        PlatformSections(platforms: matches, favoriteSlugs: favoriteSlugs, editor: editor)
      }
      .overlay {
        if !isSearching {
          ContentUnavailableView {
            Label("Find a Platform", systemImage: "magnifyingglass")
          } description: {
            Text("Search by name or manufacturer.")
          }
        } else if matches.isEmpty {
          ContentUnavailableView.search(text: searchText)
        }
      }
      .navigationTitle("Search")
      .searchable(text: $searchText, prompt: "Platforms")
      .platformDestination(in: platforms)
      .favoritesAlert(editor)
    }
  }
}
