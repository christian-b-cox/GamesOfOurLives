import GamesCore
import OSLog
import SwiftData
import SwiftUI

@main struct GamesOfOurLivesApp: App {
  let userContainer: ModelContainer
  let catalogContainer: ModelContainer
  let catalogService: CatalogService
  let gameSearch: GameSearch

  init() {
    do {
      userContainer = try UserStore.makeContainer(
        cloudKitContainerID: "iCloud.io.github.christian-b-cox.GamesOfOurLives")
      catalogContainer = try CatalogStore.makeContainer(directory: .cachesDirectory)
      gameSearch = GameSearch(directory: .cachesDirectory, bundledFiles: Bundle.main.resourceURL)
      catalogService = CatalogService(
        container: catalogContainer,
        search: gameSearch,
        bundledFiles: Bundle.main.resourceURL,
        baseURL: URL(string: "https://christian-b-cox.github.io/GamesOfOurLives/v1/")!)
    } catch {
      // Crashing leaves a user store that won't open untouched. Deleting it would lose the data.
      fatalError("Couldn't open the stores: \(error)")
    }
  }

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environment(\.catalogContainer, catalogContainer)
        .task {
          do {
            try await catalogService.refreshIndex()
          } catch {
            // Expected offline. The app works from what's in the store, and the next launch retries.
            Logger(subsystem: "GamesOfOurLives", category: "Catalog")
              .error("Couldn't refresh the catalog index: \(error)")
          }
        }
    }
    .modelContainer(userContainer)
  }
}

extension EnvironmentValues {
  /// The catalog store. `.modelContainer` holds the user store, which is the one `@Query` reads.
  @Entry var catalogContainer: ModelContainer?
}
