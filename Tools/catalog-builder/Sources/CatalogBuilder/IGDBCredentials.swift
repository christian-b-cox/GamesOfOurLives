/// The Twitch app credentials that IGDB uses.
///
/// Read only from the environment, never from arguments or files: arguments
/// end up in shell history and process listings, and a file can be
/// committed by accident. Locally, `run-local.sh` exports them from the
/// Keychain; in CI, they come from the `igdb` environment's secrets.
public struct IGDBCredentials: Sendable {
  public static let clientIDVariable = "TWITCH_CLIENT_ID"
  public static let clientSecretVariable = "TWITCH_CLIENT_SECRET"

  let clientID: String
  let clientSecret: String

  public init(clientID: String, clientSecret: String) {
    self.clientID = clientID
    self.clientSecret = clientSecret
  }

  /// Fails naming the variable that's missing or empty, never a value.
  public init(environment: [String: String]) throws {
    func value(of name: String) throws -> String {
      guard let value = environment[name], !value.isEmpty else {
        throw CatalogBuilderError.missingEnvironmentVariable(name)
      }
      return value
    }
    self.init(
      clientID: try value(of: Self.clientIDVariable),
      clientSecret: try value(of: Self.clientSecretVariable)
    )
  }
}

// Redacted, so printing, interpolating or dumping credentials can't leak
// them into a log.
extension IGDBCredentials: CustomStringConvertible, CustomDebugStringConvertible,
  CustomReflectable
{
  public var description: String { "IGDBCredentials(<redacted>)" }
  public var debugDescription: String { description }
  public var customMirror: Mirror { Mirror(self, children: []) }
}
