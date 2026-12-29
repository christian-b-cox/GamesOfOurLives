import GamesCore
import OSLog
import SwiftData
import SwiftUI

@main struct GamesOfOurLivesApp: App {
  let userContainer: ModelContainer
  let catalogContainer: ModelContainer
  let platforms: PlatformsObserver
  let catalogService: CatalogService
  let gameSearch: GameSearch

  init() {
    do {
      let testFolder = UITestRun.folder
      let caches = testFolder ?? .cachesDirectory
      if let testFolder {
        userContainer = try UserStore.makeLocalContainer(directory: testFolder)
      } else {
        userContainer = try UserStore.makeContainer(
          cloudKitContainerID: "iCloud.io.github.christian-b-cox.GamesOfOurLives")
      }
      catalogContainer = try CatalogStore.makeContainer(directory: caches)
      // One observer, shared by every screen that lists platforms.
      platforms = try PlatformsObserver(modelContainer: catalogContainer)
      gameSearch = GameSearch(directory: caches, bundledFiles: Bundle.main.resourceURL)
      catalogService = CatalogService(
        container: catalogContainer,
        search: gameSearch,
        bundledFiles: Bundle.main.resourceURL,
        baseURL: URL(string: "https://christian-b-cox.github.io/GamesOfOurLives/v1/")!,
        // A UI test is always offline, so it sees only the bundled catalog.
        fetch: testFolder == nil
          ? CatalogService.urlSessionFetch()
          : { @Sendable _ in throw URLError(.notConnectedToInternet) })
    } catch {
      // Crashing leaves a user store that won't open untouched. Deleting it would lose the data.
      fatalError("Couldn't open the stores: \(error)")
    }
  }

  var body: some Scene {
    WindowGroup {
      ContentView()
        .environment(\.catalogContainer, catalogContainer)
        .environment(platforms)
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
  /// The catalog store. `.modelContainer` holds the user store, which is the one `@Query` reads, so
  /// catalog data is read with a `ResultsObserver` instead.
  @Entry var catalogContainer: ModelContainer?
}

/// Every platform in the catalog store, in no order, kept up to date.
typealias PlatformsObserver = ResultsObserver<CatalogPlatform, Never>
