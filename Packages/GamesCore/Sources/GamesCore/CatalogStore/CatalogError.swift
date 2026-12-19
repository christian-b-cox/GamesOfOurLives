/// Why a catalog check or download failed, besides the errors `URLSession`, decoding and SwiftData
/// throw.
public nonisolated enum CatalogError: Error, Equatable {
  /// The server answered with something other than 200, or 304 to a conditional request.
  case badResponse(status: Int?)
  /// The index doesn't have this platform.
  case unknownPlatform(String)
  /// A platform's file turned out to hold another platform's games.
  case wrongPlatform(String)
}
