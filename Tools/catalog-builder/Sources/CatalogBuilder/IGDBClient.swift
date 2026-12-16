import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Sends Apicalypse queries to the IGDB v4 API within its rate limit.
///
/// An actor because the rate limiter's next free slot is shared mutable
/// state, should a later caller send requests concurrently.
public actor IGDBClient {
  /// IGDB's maximum `limit`.
  static let pageSize = 500
  static let maxAttempts = 5
  static let baseURL = URL(string: "https://api.igdb.com/v4/")!

  private let clientID: String
  private let accessToken: String
  private let transport: any HTTPTransport
  private let minimumInterval: Duration
  private let sleep: @Sendable (Duration) async throws -> Void
  private let clock = ContinuousClock()
  private var nextSlot: ContinuousClock.Instant

  /// - Parameters:
  ///   - minimumInterval: Time between request starts. IGDB allows 4
  ///     requests a second (and 8 open at once, which one at a time never
  ///     reaches).
  ///   - sleep: Injected so tests don't wait.
  public init(
    clientID: String,
    accessToken: String,
    transport: any HTTPTransport = URLSessionTransport(),
    minimumInterval: Duration = .milliseconds(250),
    sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
  ) {
    self.clientID = clientID
    self.accessToken = accessToken
    self.transport = transport
    self.minimumInterval = minimumInterval
    self.sleep = sleep
    self.nextSlot = clock.now
  }

  /// Posts one query and returns the response body.
  ///
  /// Retries `429 Too Many Requests`, 5xx and transient network errors
  /// (`isTransient`) with exponential backoff: at most `maxAttempts`
  /// attempts, waiting 1, 2, 4 and 8 seconds between them. Any other
  /// failure throws at once, with IGDB's message for an HTTP error.
  public func post(_ endpoint: String, query: String) async throws -> Data {
    let request = makeRequest(endpoint, query: query)
    var attempt = 1
    while true {
      try await waitForSlot()
      let data: Data
      let response: HTTPURLResponse
      do {
        (data, response) = try await transport.send(request)
      } catch let error as URLError where Self.isTransient(error) && attempt < Self.maxAttempts {
        try await backOff(after: attempt)
        attempt += 1
        continue
      }
      let status = response.statusCode
      if (200..<300).contains(status) {
        return data
      }
      let isRetryable = status == 429 || (500..<600).contains(status)
      guard isRetryable, attempt < Self.maxAttempts else {
        throw CatalogBuilderError.httpStatus(
          status,
          url: request.url?.absoluteString ?? endpoint,
          message: String(decoding: data.prefix(500), as: UTF8.self)
        )
      }
      try await backOff(after: attempt)
      attempt += 1
    }
  }

  /// Network failures that a later attempt may not hit. Others (a bad URL,
  /// a TLS failure) would fail the same way again.
  static func isTransient(_ error: URLError) -> Bool {
    switch error.code {
    case .timedOut, .networkConnectionLost, .notConnectedToInternet,
      .cannotConnectToHost, .cannotFindHost, .dnsLookupFailed:
      true
    default:
      false
    }
  }

  /// 1, 2, 4, 8 seconds after attempts 1, 2, 3, 4.
  private func backOff(after attempt: Int) async throws {
    try await sleep(.seconds(1 << (attempt - 1)))
  }

  /// Fetches every row that matches `filter`, a list of conditions joined
  /// with `&`.
  ///
  /// Pages by id (`id > last`, sorted by id) rather than with `offset`.
  /// Each page is still one request for up to 500 rows, but rows added or
  /// removed during the run can't shift later pages, so none are skipped
  /// or repeated.
  func fetchAll<Row: Decodable & Sendable & Identifiable>(
    _ type: Row.Type,
    from endpoint: String,
    fields: String,
    filter: String
  ) async throws -> [Row] where Row.ID == Int {
    var rows: [Row] = []
    var lastID = 0
    while true {
      let query = """
        fields \(fields); where \(filter) & id > \(lastID); \
        sort id asc; limit \(Self.pageSize);
        """
      let page = try JSONDecoder().decode([Row].self, from: try await post(endpoint, query: query))
      rows += page
      guard page.count == Self.pageSize, let last = page.last else {
        return rows
      }
      lastID = last.id
    }
  }

  private func makeRequest(_ endpoint: String, query: String) -> URLRequest {
    var request = URLRequest(url: Self.baseURL.appending(path: endpoint))
    request.httpMethod = "POST"
    request.setValue(clientID, forHTTPHeaderField: "Client-ID")
    request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
    request.setValue("application/json", forHTTPHeaderField: "Accept")
    request.setValue("text/plain", forHTTPHeaderField: "Content-Type")
    request.httpBody = Data(query.utf8)
    return request
  }

  /// Waits until this request may start.
  ///
  /// The slot is claimed *before* suspending, so concurrent callers (the
  /// actor is reentrant across the `await`) each get their own slot
  /// instead of all seeing the same free one.
  private func waitForSlot() async throws {
    let now = clock.now
    let slot = max(now, nextSlot)
    nextSlot = slot.advanced(by: minimumInterval)
    let delay = now.duration(to: slot)
    if delay > .zero {
      try await sleep(delay)
    }
  }
}
