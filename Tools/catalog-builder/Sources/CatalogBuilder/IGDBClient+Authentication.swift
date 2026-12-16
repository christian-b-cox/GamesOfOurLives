import Foundation

extension IGDBClient {
  /// A client for the credentials in the environment, with a fresh token.
  public static func authenticated(
    environment: [String: String] = ProcessInfo.processInfo.environment,
    transport: any HTTPTransport = URLSessionTransport()
  ) async throws -> IGDBClient {
    let credentials = try IGDBCredentials(environment: environment)
    let token = try await TwitchAuthenticator(transport: transport).accessToken(for: credentials)
    return IGDBClient(clientID: credentials.clientID, accessToken: token, transport: transport)
  }
}
