/// Everything the builder can fail with. Messages never include
/// credentials or tokens.
public enum CatalogBuilderError: Error, Equatable, CustomStringConvertible {
  case missingEnvironmentVariable(String)
  /// A non-success HTTP status. `message` is the server's explanation.
  case httpStatus(Int, url: String, message: String)
  case nonHTTPResponse
  case invalidConfig(String)
  case unknownPlatform(String)

  public var description: String {
    switch self {
    case .missingEnvironmentVariable(let name):
      "Environment variable \(name) is missing or empty (see Tools/catalog-builder/README.md)."
    case .httpStatus(let status, let url, let message):
      "HTTP \(status) from \(url): \(message)"
    case .nonHTTPResponse:
      "The server's response wasn't HTTP."
    case .invalidConfig(let problem):
      "platforms.yml: \(problem)."
    case .unknownPlatform(let slug):
      "No platform with slug \(slug) in platforms.yml."
    }
  }
}
