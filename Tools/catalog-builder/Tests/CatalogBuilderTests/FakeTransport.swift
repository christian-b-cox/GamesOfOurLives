import Foundation

@testable import CatalogBuilder

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Throws `failures` first, then replays canned responses, in order, and
/// records the requests it was sent.
actor FakeTransport: HTTPTransport {
  private var failures: [URLError]
  private var responses: [(status: Int, body: String)]
  private(set) var requests: [URLRequest] = []

  init(failing failures: [URLError] = [], _ responses: [(status: Int, body: String)]) {
    self.failures = failures
    self.responses = responses
  }

  func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
    requests.append(request)
    if !failures.isEmpty {
      throw failures.removeFirst()
    }
    guard !responses.isEmpty else {
      throw URLError(.resourceUnavailable)
    }
    let (status, body) = responses.removeFirst()
    let response = HTTPURLResponse(
      url: request.url!,
      statusCode: status,
      httpVersion: "HTTP/1.1",
      headerFields: nil
    )!
    return (Data(body.utf8), response)
  }

  /// The bodies of the requests sent, as text.
  var bodies: [String] {
    requests.map { String(decoding: $0.httpBody ?? Data(), as: UTF8.self) }
  }
}
