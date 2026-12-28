import GamesCore
import SwiftData
import SwiftUI

/// Platforms as list sections, one per manufacturer. Swiping or holding a row favorites it.
struct PlatformSections: View {
  let platforms: [CatalogPlatform]
  let favoriteSlugs: [String]
  let editor: FavoritesEditor
  @Environment(\.modelContext) private var modelContext

  var body: some View {
    ForEach(PlatformSection.sections(of: platforms)) { section in
      Section(section.manufacturer) {
        ForEach(section.platforms, id: \.slug) { platform in
          let isFavorite = favoriteSlugs.contains(platform.slug)
          let button = FavoriteButton(isFavorite: isFavorite) {
            editor.setFavorite(!isFavorite, platform.slug, in: modelContext)
          }
          NavigationLink(value: platform.slug) {
            PlatformRow(platform: platform, isFavorite: isFavorite)
          }
          .swipeActions(edge: .leading) { button.tint(.favorite) }
          .contextMenu { button }
        }
      }
    }
  }
}

private struct PlatformRow: View {
  let platform: CatalogPlatform
  let isFavorite: Bool

  var body: some View {
    LabeledContent {
      if let count = platform.gameCount {
        Text("^[\(count) game](inflect: true)")
      }
    } label: {
      HStack {
        Text(platform.name)
        if isFavorite {
          Image(systemName: "star.fill")
            .imageScale(.small)
            .foregroundStyle(.favorite)
            .accessibilityLabel("Favorite")
        }
      }
    }
  }
}

/// Adds a platform to the favorites, or removes it.
struct FavoriteButton: View {
  let isFavorite: Bool
  let action: () -> Void

  var body: some View {
    if isFavorite {
      Button("Unfavorite", systemImage: "star.slash", action: action)
    } else {
      Button("Favorite", systemImage: "star", action: action)
    }
  }
}

extension View {
  /// Opens a platform's screen from a link whose value is its slug.
  func platformDestination(in platforms: [CatalogPlatform]) -> some View {
    navigationDestination(for: String.self) { slug in
      if let platform = platforms.first(where: { $0.slug == slug }) {
        PlatformScreen(platform: platform)
      }
    }
  }
}
