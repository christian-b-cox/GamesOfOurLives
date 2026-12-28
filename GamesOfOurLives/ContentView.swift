import SwiftUI

/// The app's tabs. It opens on the Library, which sends a new user to Platforms or Search.
struct ContentView: View {
  private enum AppTab { case library, lists, platforms, search }

  @State private var selection = AppTab.library

  var body: some View {
    TabView(selection: $selection) {
      Tab("Library", systemImage: "books.vertical", value: .library) {
        LibraryTab(browsePlatforms: { selection = .platforms }, search: { selection = .search })
      }
      Tab("Lists", systemImage: "list.number", value: .lists) {
        ListsTab()
      }
      Tab("Platforms", systemImage: "gamecontroller", value: .platforms) {
        PlatformsTab()
      }
      // The search role sets the tab apart at the end of the tab bar, with the system's icon.
      Tab("Search", systemImage: "magnifyingglass", value: .search, role: .search) {
        SearchTab()
      }
    }
  }
}

/// Stands in for the Library, which isn't built yet.
private struct LibraryTab: View {
  let browsePlatforms: () -> Void
  let search: () -> Void

  var body: some View {
    NavigationStack {
      ContentUnavailableView {
        Label("No Games Yet", systemImage: "books.vertical")
      } description: {
        Text("Games you've played will show up here.")
      } actions: {
        Button("Browse Platforms", action: browsePlatforms)
          .buttonStyle(.borderedProminent)
        Button("Search", action: search)
      }
      .navigationTitle("Library")
      .toolbar { SettingsButton() }
    }
  }
}

/// Stands in for the Lists tab, which isn't built yet.
private struct ListsTab: View {
  var body: some View {
    NavigationStack {
      ContentUnavailableView {
        Label("No Lists Yet", systemImage: "list.number")
      } description: {
        Text("Your ranked lists will show up here.")
      }
      .navigationTitle("Lists")
      .toolbar { SettingsButton() }
    }
  }
}
