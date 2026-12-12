/// How often a platform's file is rebuilt, and so how often the app
/// re-checks it (an ETag request). Adding a case is a format break (older
/// apps would fail to decode the index), so it means `v2/`.
public enum RefreshTier: String, Codable, Hashable, Sendable, CaseIterable {
  /// Rebuilt every day: platforms still getting regular releases.
  case daily
  /// Rebuilt on the 1st of each month: older platforms, so the occasional
  /// late release or IGDB correction still arrives.
  case monthly
}
