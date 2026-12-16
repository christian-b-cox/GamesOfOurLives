/// The expanded `game` of a release date.
struct IGDBGame: Decodable, Sendable, Hashable {
  var id: Int
  var name: String?
  var genres: [IGDBGenre]?
  var cover: IGDBCover?
  /// An `IGDBGameStatus` id; absent for most released games.
  var gameStatus: Int?

  enum CodingKeys: String, CodingKey {
    case id
    case name
    case genres
    case cover
    case gameStatus = "game_status"
  }
}
