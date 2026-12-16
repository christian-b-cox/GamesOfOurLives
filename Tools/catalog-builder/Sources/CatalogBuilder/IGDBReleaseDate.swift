/// One row of IGDB's `release_dates`: a game's release on one platform in
/// one region. Only the fields `PlatformReleaseQuery` asks for.
struct IGDBReleaseDate: Decodable, Sendable, Identifiable {
  var id: Int
  /// An `IGDBDateFormat` id: how much of the date is known.
  var dateFormat: Int?
  /// The release day as a Unix timestamp, at midnight UTC. The only source
  /// of the day: IGDB documents a `d` field but doesn't return it.
  var date: Int?
  /// Used only when `date` is missing.
  var year: Int?
  var month: Int?
  /// Expanded (`game.name`, ...), so an object rather than an id.
  var game: IGDBGame?

  enum CodingKeys: String, CodingKey {
    case id
    case dateFormat = "date_format"
    case date
    case year = "y"
    case month = "m"
    case game
  }
}
