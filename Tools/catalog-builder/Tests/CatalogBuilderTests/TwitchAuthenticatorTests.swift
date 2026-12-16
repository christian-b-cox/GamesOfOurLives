import Foundation
import Testing

@testable import CatalogBuilder

struct TwitchAuthenticatorTests {
  static let credentials = IGDBCredentials(clientID: "abc", clientSecret: "s3cr&t+=")

  @Test func postsCredentialsInAFormBody() {
    let request = TwitchAuthenticator.tokenRequest(for: Self.credentials)
    #expect(request.httpMethod == "POST")
    #expect(request.url?.absoluteString == "https://id.twitch.tv/oauth2/token")
    let contentType = request.value(forHTTPHeaderField: "Content-Type")
    #expect(contentType == "application/x-www-form-urlencoded")
    let body = String(decoding: request.httpBody ?? Data(), as: UTF8.self)
    #expect(body == "client_id=abc&client_secret=s3cr%26t%2B%3D&grant_type=client_credentials")
  }

  @Test func returnsTheAccessToken() async throws {
    let transport = FakeTransport([
      (200, #"{"access_token":"tok123","expires_in":5011271,"token_type":"bearer"}"#)
    ])
    let authenticator = TwitchAuthenticator(transport: transport)
    let token = try await authenticator.accessToken(for: Self.credentials)
    #expect(token == "tok123")
  }

  @Test func reportsTwitchsMessage() async {
    let transport = FakeTransport([(400, #"{"status":400,"message":"invalid client secret"}"#)])
    await #expect(
      throws: CatalogBuilderError.httpStatus(
        400,
        url: "https://id.twitch.tv/oauth2/token",
        message: "invalid client secret"
      )
    ) {
      try await TwitchAuthenticator(transport: transport).accessToken(for: Self.credentials)
    }
  }
}
