import Testing

@testable import CatalogBuilder

struct IGDBCredentialsTests {
  @Test func readsBothVariables() throws {
    let credentials = try IGDBCredentials(environment: [
      "TWITCH_CLIENT_ID": "id",
      "TWITCH_CLIENT_SECRET": "secret",
    ])
    #expect(credentials.clientID == "id")
    #expect(credentials.clientSecret == "secret")
  }

  @Test func namesTheMissingVariable() {
    #expect(throws: CatalogBuilderError.missingEnvironmentVariable("TWITCH_CLIENT_SECRET")) {
      try IGDBCredentials(environment: ["TWITCH_CLIENT_ID": "id"])
    }
  }

  @Test func treatsEmptyAsMissing() {
    #expect(throws: CatalogBuilderError.missingEnvironmentVariable("TWITCH_CLIENT_ID")) {
      try IGDBCredentials(environment: ["TWITCH_CLIENT_ID": "", "TWITCH_CLIENT_SECRET": "secret"])
    }
  }

  @Test func neverPrintsItsValues() {
    let credentials = IGDBCredentials(clientID: "the-id", clientSecret: "the-secret")
    var dumped = ""
    dump(credentials, to: &dumped)
    for text in ["\(credentials)", String(reflecting: credentials), dumped] {
      #expect(!text.contains("the-id"))
      #expect(!text.contains("the-secret"))
    }
  }
}
