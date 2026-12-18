import GamesCore
import SwiftData
import SwiftUI

@main struct GamesOfOurLivesApp: App {
  let userContainer: ModelContainer
  let catalogContainer: ModelContainer

  init() {
    do {
      userContainer = try UserStore.makeContainer(
        cloudKitContainerID: "iCloud.io.github.christian-b-cox.GamesOfOurLives")
      catalogContainer = try CatalogStore.makeContainer(directory: .cachesDirectory)
    } catch {
      // Crashing leaves a user store that won't open untouched. Deleting it would lose the data.
      fatalError("Couldn't open the stores: \(error)")
    }
  }

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environment(\.catalogContainer, catalogContainer)
    }
    .modelContainer(userContainer)
  }
}

extension EnvironmentValues {
  /// The catalog store. `.modelContainer` holds the user store, which is the one `@Query` reads.
  @Entry var catalogContainer: ModelContainer?
}
