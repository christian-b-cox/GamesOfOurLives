import Foundation
import Testing

@testable import GamesCore

struct PlayStatusTests {
  @Test(arguments: PlayStatus.known)
  func knownStatusRoundTrips(_ status: PlayStatus) {
    #expect(PlayStatus(rawValue: status.rawValue) == status)
  }

  // Pinned case by case, so reordering `known` for display doesn't touch this test.
  @Test(arguments: [
    (PlayStatus.notPlayed, "notPlayed"), (.wishlist, "wishlist"), (.backlog, "backlog"),
    (.playing, "playing"), (.played, "played"), (.paused, "paused"), (.quit, "quit"),
    (.beaten, "beaten"),
  ])
  func storedStringDoesntChange(_ status: PlayStatus, _ rawValue: String) {
    #expect(status.rawValue == rawValue)
  }

  @Test func knownListsEveryStatusOnce() {
    #expect(Set(PlayStatus.known).count == 8)
  }

  @Test func unknownStringIsKept() {
    let status = PlayStatus(rawValue: "abandoned")
    #expect(status == .unknown("abandoned"))
    #expect(status.rawValue == "abandoned")
  }

  @Test func encodesAsItsRawValue() throws {
    let data = try JSONEncoder().encode([PlayStatus.beaten, .unknown("abandoned")])
    #expect(String(decoding: data, as: UTF8.self) == #"["beaten","abandoned"]"#)
    let decoded = try JSONDecoder().decode([PlayStatus].self, from: data)
    #expect(decoded == [.beaten, .unknown("abandoned")])
  }
}
