import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Gets an IGDB access token from Twitch.
public struct TwitchAuthenticator: Sendable {
  static let tokenURL = URL(string: "https://id.twitch.tv/oauth2/token")!

  private let transport: any HTTPTransport

  public init(transport: any HTTPTransport = URLSessionTransport()) {
    self.transport = transport
  }

  /// Gets an app access token with the client-credentials grant.
  ///
  /// The token lasts about two months (`expires_in`), far longer than a
  /// run, so each run fetches a fresh one and never stores or refreshes it.
  public func accessToken(for credentials: IGDBCredentials) async throws -> String {
    let (data, response) = try await transport.send(Self.tokenRequest(for: credentials))
    guard response.statusCode == 200 else {
      // Only Twitch's `message` field, not the raw body.
      let message = (try? JSONDecoder().decode(ErrorResponse.self, from: data))?.message
      throw CatalogBuilderError.httpStatus(
        response.statusCode,
        url: Self.tokenURL.absoluteString,
        message: message ?? "no message"
      )
    }
    return try JSONDecoder().decode(TokenResponse.self, from: data).accessToken
  }

  /// The credentials go in a form-encoded POST body, as Twitch's docs show,
  /// not in the query string, where proxies and server logs record URLs.
  static func tokenRequest(for credentials: IGDBCredentials) -> URLRequest {
    var request = URLRequest(url: tokenURL)
    request.httpMethod = "POST"
    request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
    request.httpBody = formEncoded([
      ("client_id", credentials.clientID),
      ("client_secret", credentials.clientSecret),
      ("grant_type", "client_credentials"),
    ])
    return request
  }

  private static func formEncoded(_ fields: [(String, String)]) -> Data {
    // Unreserved characters only (RFC 3986), so "+", "&" and "=" in a value
    // are escaped.
    var allowed = CharacterSet.alphanumerics
    allowed.insert(charactersIn: "-._~")
    let pairs = fields.map { name, value in
      "\(name)=\(value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")"
    }
    return Data(pairs.joined(separator: "&").utf8)
  }

  private struct TokenResponse: Decodable {
    let accessToken: String

    enum CodingKeys: String, CodingKey {
      case accessToken = "access_token"
    }
  }

  private struct ErrorResponse: Decodable {
    let message: String
  }
}
