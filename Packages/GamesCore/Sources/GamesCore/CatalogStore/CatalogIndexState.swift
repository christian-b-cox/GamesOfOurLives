import Foundation
import SwiftData

/// What's known about the last `index.json` the app fetched. The store has at most one.
///
/// It's in the catalog store, not `UserDefaults`, so that it's deleted along with the platforms. An
/// ETag that outlived them would get "not modified" for an index the app no longer has.
@Model final nonisolated class CatalogIndexState {
  /// For a conditional request, so an unchanged index isn't sent again.
  var etag: String?
  /// When the server last answered, whether or not the index had changed.
  var checkedAt: Date

  init(etag: String?, checkedAt: Date) {
    self.etag = etag
    self.checkedAt = checkedAt
  }
}
