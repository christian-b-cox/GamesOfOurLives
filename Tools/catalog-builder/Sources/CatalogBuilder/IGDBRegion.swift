/// Ids in IGDB's `release_date_regions` table (the old `region` enum
/// values; see `IGDBDateFormat`). Only the ones the builder uses.
enum IGDBRegion: Int {
  case northAmerica = 2
  /// A single date for everywhere, common for digital releases, so it
  /// counts as a US release.
  case worldwide = 8

  static let usRegions: [IGDBRegion] = [.northAmerica, .worldwide]
}
