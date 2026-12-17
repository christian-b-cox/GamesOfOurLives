/// One game across all its platforms.
///
/// Carries the game-level fields a list entry's snapshot needs (title,
/// year, genres, cover), so a game can be added from search without
/// downloading a platform file.
public struct SearchEntry: Codable, Hashable, Sendable {
  public var igdbID: Int
  public var title: String
  /// Year of the earliest US release on any platform, if known.
  public var year: Int?
  /// Slugs of the platforms the game was released on.
  public var platforms: [String]
  public var genres: [String]
  /// IGDB image id; the app builds the URL and picks the size.
  public var coverImageID: String?
  /// How widely played the game is; the same scale as `GameEntry.popularity`.
  public var popularity: Int?

  public init(
    igdbID: Int,
    title: String,
    year: Int?,
    platforms: [String],
    genres: [String],
    coverImageID: String?,
    popularity: Int? = nil
  ) {
    self.igdbID = igdbID
    self.title = title
    self.year = year
    self.platforms = platforms
    self.genres = genres
    self.coverImageID = coverImageID
    self.popularity = popularity
  }
}
