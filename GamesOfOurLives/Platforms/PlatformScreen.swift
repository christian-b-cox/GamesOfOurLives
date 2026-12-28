import GamesCore
import SwiftUI

/// Stands in for a platform's list of games, which isn't built yet.
struct PlatformScreen: View {
  let platform: CatalogPlatform

  var body: some View {
    ContentUnavailableView {
      Label(platform.name, systemImage: "gamecontroller")
    } description: {
      if let count = platform.gameCount {
        Text("Its ^[\(count) game](inflect: true) will show up here.")
      }
    }
    .navigationTitle(platform.name)
    .navigationBarTitleDisplayMode(.inline)
  }
}
