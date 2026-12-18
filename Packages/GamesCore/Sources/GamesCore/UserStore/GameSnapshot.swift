/// The game details that a play record or list entry copies when it's made.
///
/// With a copy, the Library and lists can show, sort and filter games from the user store alone:
/// there are no joins across stores, a platform's catalog file needn't be downloaded, and custom
/// games work the same way.
public nonisolated struct GameSnapshot: Hashable, Codable, Sendable {
  public var title: String
  public var year: Int?
  public var genres: [String]
  public var coverImageID: String?

  public init(title: String, year: Int? = nil, genres: [String] = [], coverImageID: String? = nil) {
    self.title = title
    self.year = year
    self.genres = genres
    self.coverImageID = coverImageID
  }
}
