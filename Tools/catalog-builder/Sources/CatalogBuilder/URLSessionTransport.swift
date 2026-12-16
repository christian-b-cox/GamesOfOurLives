import Foundation

#if canImport(FoundationNetworking)
// On Linux, URLSession lives in a separate module.
import FoundationNetworking
#endif

/// The real network, through `URLSession.shared`.
public struct URLSessionTransport: HTTPTransport {
  public init() {}

  public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
    let (data, response) = try await URLSession.shared.data(for: request)
    guard let response = response as? HTTPURLResponse else {
      throw CatalogBuilderError.nonHTTPResponse
    }
    return (data, response)
  }
}
