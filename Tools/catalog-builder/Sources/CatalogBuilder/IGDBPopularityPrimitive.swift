/// One row of IGDB's `popularity_primitives`: one game's value for one popularity type.
struct IGDBPopularityPrimitive: Decodable, Sendable, Identifiable {
  var id: Int
  var gameID: Int
  var value: Double

  enum CodingKeys: String, CodingKey {
    case id
    case gameID = "game_id"
    case value
  }
}
