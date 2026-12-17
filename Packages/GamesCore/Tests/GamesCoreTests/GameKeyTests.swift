import Foundation
import Testing

@testable import GamesCore

struct GameKeyTests {
  @Test func igdbRoundTrips() {
    let key = GameKey.igdb(1942)
    #expect(key.rawValue == "igdb:1942")
    #expect(GameKey(rawValue: key.rawValue) == key)
  }

  @Test func customRoundTrips() throws {
    let uuid = try #require(UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E5F"))
    let key = GameKey.custom(uuid)
    #expect(key.rawValue == "custom:E621E1F8-C36C-495A-93FC-0C247A3E6E5F")
    #expect(GameKey(rawValue: key.rawValue) == key)
  }

  @Test func encodesAsItsRawValue() throws {
    let data = try JSONEncoder().encode([GameKey.igdb(1942)])
    #expect(String(decoding: data, as: UTF8.self) == #"["igdb:1942"]"#)
    #expect(try JSONDecoder().decode([GameKey].self, from: data) == [.igdb(1942)])
  }

  @Test(arguments: [
    "", "igdb", "igdb:", "igdb:abc", "igdb:0", "igdb:-3", "igdb:+5", "igdb:05",
    "custom:", "custom:not-a-uuid", "steam:123", "IGDB:5",
  ])
  func rejectsMalformed(_ raw: String) {
    #expect(GameKey(rawValue: raw) == nil)
  }
}
