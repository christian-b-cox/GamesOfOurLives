/// An expanded cover. The app builds the URL from `imageID`:
/// `https://images.igdb.com/igdb/image/upload/t_{size}/{imageID}.jpg`.
struct IGDBCover: Decodable, Sendable, Hashable {
  var id: Int
  var imageID: String?

  enum CodingKeys: String, CodingKey {
    case id
    case imageID = "image_id"
  }
}
