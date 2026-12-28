import GamesCore
import OSLog
import SwiftData
import SwiftUI

/// Changes the favorites for a screen, and tells it when a change couldn't be saved.
@Observable final class FavoritesEditor {
  var saveFailed = false

  func setFavorite(_ isFavorite: Bool, _ slug: String, in context: ModelContext) {
    save { try FavoritePlatforms.setFavorite(isFavorite, slug: slug, in: context) }
  }

  /// Moves a favorite to just before another one, or to the end if that's nil.
  func move(_ slug: String, before target: String?, in context: ModelContext) {
    save { try FavoritePlatforms.move(slug, before: target, in: context) }
  }

  private func save(_ change: () throws -> Void) {
    do {
      try change()
    } catch {
      Logger(subsystem: "GamesOfOurLives", category: "Favorites")
        .error("Couldn't save the favorites: \(error)")
      saveFailed = true
    }
  }
}

extension View {
  /// Tells the user when `editor` couldn't save a change.
  func favoritesAlert(_ editor: FavoritesEditor) -> some View {
    @Bindable var editor = editor
    return alert("Couldn't Save Your Favorites", isPresented: $editor.saveFailed) {
    } message: {
      Text("Nothing was changed. Please try again.")
    }
  }
}
