import Foundation
import Testing

@testable import CatalogBuilder

struct IGDBClientTests {
  struct Row: Decodable, Sendable, Identifiable {
    var id: Int
  }

  static func makeClient(_ transport: FakeTransport) -> IGDBClient {
    IGDBClient(
      clientID: "abc",
      accessToken: "tok",
      transport: transport,
      minimumInterval: .zero,
      sleep: { _ in }
    )
  }

  /// A JSON array of rows with ids `ids`.
  static func page(_ ids: some Sequence<Int>) -> String {
    "[" + ids.map { #"{"id":\#($0)}"# }.joined(separator: ",") + "]"
  }

  @Test func sendsIGDBHeaders() async throws {
    let transport = FakeTransport([(200, "[]")])
    _ = try await Self.makeClient(transport).post("games", query: "fields name;")
    let request = try #require(await transport.requests.first)
    #expect(request.httpMethod == "POST")
    #expect(request.url?.absoluteString == "https://api.igdb.com/v4/games")
    #expect(request.value(forHTTPHeaderField: "Client-ID") == "abc")
    #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer tok")
    #expect(await transport.bodies == ["fields name;"])
  }

  @Test func pagesByIDUntilAShortPage() async throws {
    let transport = FakeTransport([
      (200, Self.page(1...500)),
      (200, Self.page(501...1000)),
      (200, Self.page(1001...1003)),
    ])
    let rows = try await Self.makeClient(transport).fetchAll(
      Row.self, from: "release_dates", fields: "y", filter: "platform = 18"
    )
    #expect(rows.map(\.id) == Array(1...1003))
    let expectedBodies = [0, 500, 1000].map {
      "fields y; where platform = 18 & id > \($0); sort id asc; limit 500;"
    }
    #expect(await transport.bodies == expectedBodies)
  }

  @Test func stopsAfterAnEmptyPage() async throws {
    let transport = FakeTransport([(200, Self.page(1...500)), (200, "[]")])
    let rows = try await Self.makeClient(transport).fetchAll(
      Row.self, from: "release_dates", fields: "y", filter: "platform = 18"
    )
    #expect(rows.count == 500)
    #expect(await transport.requests.count == 2)
  }

  @Test func retriesTooManyRequests() async throws {
    let transport = FakeTransport([(429, ""), (503, ""), (200, "[]")])
    _ = try await Self.makeClient(transport).post("games", query: "fields name;")
    #expect(await transport.requests.count == 3)
  }

  @Test func givesUpAfterMaxAttempts() async {
    let transport = FakeTransport(Array(repeating: (429, "slow down"), count: 5))
    await #expect(throws: CatalogBuilderError.self) {
      try await Self.makeClient(transport).post("games", query: "fields name;")
    }
    #expect(await transport.requests.count == 5)
  }

  @Test func retriesTransientNetworkErrors() async throws {
    let transport = FakeTransport(
      failing: [URLError(.timedOut), URLError(.networkConnectionLost)],
      [(200, "[]")]
    )
    _ = try await Self.makeClient(transport).post("games", query: "fields name;")
    #expect(await transport.requests.count == 3)
  }

  @Test func givesUpOnNetworkErrorsAfterMaxAttempts() async {
    let transport = FakeTransport(failing: Array(repeating: URLError(.timedOut), count: 5), [])
    await #expect(throws: URLError(.timedOut)) {
      try await Self.makeClient(transport).post("games", query: "fields name;")
    }
    #expect(await transport.requests.count == 5)
  }

  @Test func doesNotRetryOtherNetworkErrors() async {
    let transport = FakeTransport(failing: [URLError(.badURL)], [(200, "[]")])
    await #expect(throws: URLError(.badURL)) {
      try await Self.makeClient(transport).post("games", query: "fields name;")
    }
    #expect(await transport.requests.count == 1)
  }

  @Test func backsOffExponentially() async throws {
    let sleeps = Sleeps()
    let transport = FakeTransport([(429, ""), (429, ""), (429, ""), (429, ""), (200, "[]")])
    let client = IGDBClient(
      clientID: "abc",
      accessToken: "tok",
      transport: transport,
      minimumInterval: .zero,
      sleep: { await sleeps.record($0) }
    )
    _ = try await client.post("games", query: "fields name;")
    #expect(await sleeps.durations == [.seconds(1), .seconds(2), .seconds(4), .seconds(8)])
  }

  @Test func reportsQueryErrorsWithoutRetrying() async {
    let body = #"[{"title":"Syntax Error","status":400}]"#
    let transport = FakeTransport([(400, body)])
    let url = "https://api.igdb.com/v4/games"
    await #expect(throws: CatalogBuilderError.httpStatus(400, url: url, message: body)) {
      try await Self.makeClient(transport).post("games", query: "fields;")
    }
    #expect(await transport.requests.count == 1)
  }

  @Test func spacesRequestsByTheMinimumInterval() async throws {
    let sleeps = Sleeps()
    let transport = FakeTransport([(200, "[]"), (200, "[]"), (200, "[]")])
    let client = IGDBClient(
      clientID: "abc",
      accessToken: "tok",
      transport: transport,
      minimumInterval: .seconds(10),
      sleep: { await sleeps.record($0) }
    )
    for _ in 1...3 {
      _ = try await client.post("games", query: "fields name;")
    }
    // The first request goes at once; each later one waits for its slot.
    // (The injected sleep returns at once, so the waits are almost 10s and
    // almost 20s.)
    let waits = await sleeps.durations
    #expect(waits.count == 2)
    #expect(waits.allSatisfy { $0 > .seconds(9) })
  }
}

/// Records the durations an `IGDBClient` asked to sleep for.
actor Sleeps {
  private(set) var durations: [Duration] = []

  func record(_ duration: Duration) {
    durations.append(duration)
  }
}
