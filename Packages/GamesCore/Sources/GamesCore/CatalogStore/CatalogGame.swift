import CatalogFiles
import SwiftData

/// One game as released on one platform, from that platform's games file.
///
/// A game released on several platforms has a row for each, as in the files. Rows are unique by
/// game and platform, so inserting one that already exists updates it.
@Model public final nonisolated class CatalogGame {
  #Unique<CatalogGame>([\.igdbID, \.platformSlug])
  #Index<CatalogGame>([\.platformSlug])

  public var igdbID: Int
  public var platformSlug: String
  public var title: String
  /// A `ReleaseDate`'s canonical text, such as `2027-03`, or nil while it's TBD. Read it through
  /// `usReleaseDate`. The text sorts as `ReleaseDate` does, if compared with `.lexical`.
  public private(set) var usReleaseDateText: String?
  public var genres: [String]
  public var coverImageID: String?
  /// Higher is more popular; nil means IGDB has no data. See `GameEntry.popularity`.
  public var popularity: Int?

  public init(_ entry: GameEntry, platformSlug: String) {
    igdbID = entry.igdbID
    self.platformSlug = platformSlug
    title = entry.title
    usReleaseDateText = entry.usReleaseDate?.description
    genres = entry.genres
    coverImageID = entry.coverImageID
    popularity = entry.popularity
  }

  public var usReleaseDate: ReleaseDate? {
    get { usReleaseDateText.flatMap { ReleaseDate($0) } }
    set { usReleaseDateText = newValue?.description }
  }

  public var gameKey: GameKey {
    .igdb(igdbID)
  }

  /// What a play record or list entry copies when it's made.
  public var snapshot: GameSnapshot {
    GameSnapshot(
      title: title, year: usReleaseDate?.year, genres: genres, coverImageID: coverImageID)
  }
}
