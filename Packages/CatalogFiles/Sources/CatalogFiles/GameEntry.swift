/// One game as released on one platform.
public struct GameEntry: Codable, Hashable, Sendable {
  public var igdbID: Int
  public var title: String
  /// First US release on this platform, or `nil` while it's TBD.
  public var usReleaseDate: ReleaseDate?
  public var genres: [String]
  /// IGDB image id; the app builds the URL and picks the size.
  public var coverImageID: String?

  public init(
    igdbID: Int,
    title: String,
    usReleaseDate: ReleaseDate?,
    genres: [String],
    coverImageID: String?
  ) {
    self.igdbID = igdbID
    self.title = title
    self.usReleaseDate = usReleaseDate
    self.genres = genres
    self.coverImageID = coverImageID
  }
}
