import GamesCore
import SwiftUI

/// The favorite platforms as cards, in one list row.
struct FavoriteGrid: View {
  let platforms: [CatalogPlatform]
  let open: (String) -> Void
  let remove: (String) -> Void
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    // Two columns are too narrow for the accessibility text sizes.
    let columnCount = dynamicTypeSize.isAccessibilitySize ? 1 : 2
    let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: columnCount)
    LazyVGrid(columns: columns, spacing: 12) {
      ForEach(platforms, id: \.slug) { platform in
        Button {
          open(platform.slug)
        } label: {
          FavoriteCard(platform: platform)
        }
        // In a list row, buttons with the default style would all fire at once.
        .buttonStyle(.plain)
        .contextMenu {
          FavoriteButton(isFavorite: true) { remove(platform.slug) }
        }
      }
    }
    // The cards are the row, so drop the row's own background and margins.
    .listRowBackground(Color.clear)
    .listRowInsets(EdgeInsets())
  }
}

private struct FavoriteCard: View {
  let platform: CatalogPlatform

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(platform.manufacturer)
        .font(.caption)
        .foregroundStyle(.secondary)
      Text(platform.name)
        .font(.headline)
      Spacer(minLength: 8)
      if let count = platform.gameCount {
        Text("^[\(count) game](inflect: true)")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
    }
    .frame(maxWidth: .infinity, minHeight: 80, maxHeight: .infinity, alignment: .leading)
    .padding()
    .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
    .contentShape(.rect(cornerRadius: 20))
    .accessibilityElement(children: .combine)
  }
}
