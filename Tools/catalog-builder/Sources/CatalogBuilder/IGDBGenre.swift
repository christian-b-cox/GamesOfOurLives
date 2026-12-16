/// An expanded genre, e.g. "Role-playing (RPG)".
struct IGDBGenre: Decodable, Sendable, Hashable {
  var id: Int
  var name: String?
}
