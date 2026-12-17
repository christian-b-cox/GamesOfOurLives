/// One game as released on one platform.
public struct GameEntry: Codable, Hashable, Sendable {
  public var igdbID: Int
  public var title: String
  /// First US release on this platform, or `nil` while it's TBD.
  public var usReleaseDate: ReleaseDate?
  public var genres: [String]
  /// IGDB image id; the app builds the URL and picks the size.
  public var coverImageID: String?
  /// How widely played the game is, for ordering reviews and search results: higher is more
  /// popular, and each 10 points is a factor of 10 in IGDB's "Played" share. `nil` when IGDB has
  /// no Played data, which the app sorts last. Coarse on purpose: IGDB recalculates the share
  /// daily, and a precise value would change every file's hash every day.
  public var popularity: Int?

  public init(
    igdbID: Int,
    title: String,
    usReleaseDate: ReleaseDate?,
    genres: [String],
    coverImageID: String?,
    popularity: Int? = nil
  ) {
    self.igdbID = igdbID
    self.title = title
    self.usReleaseDate = usReleaseDate
    self.genres = genres
    self.coverImageID = coverImageID
    self.popularity = popularity
  }
}
