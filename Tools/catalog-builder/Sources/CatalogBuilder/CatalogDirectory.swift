import CatalogFiles
import Foundation

/// The catalog folder: `v1/index.json`, `v1/search-index.json` and `v1/platforms/<slug>.json`.
///
/// It also carries state between runs. The workflow (item 7) checks the published catalog out into
/// it first, so a run that builds only some platforms still has every platform's file for the
/// index and search index, and the previous index for `updatedAt`.
public struct CatalogDirectory: Sendable {
  public let root: URL

  public init(root: URL) {
    self.root = root
  }

  var indexURL: URL { root.appending(path: "v1/index.json") }
  var searchIndexURL: URL { root.appending(path: "v1/search-index.json") }

  func platformURL(_ slug: String) -> URL {
    root.appending(path: "v1/platforms/\(slug).json")
  }

  /// The previous run's index, or `nil` on a first run.
  public func readIndex() throws -> CatalogIndex? {
    try read(indexURL).map { try CatalogCoding.makeDecoder().decode(CatalogIndex.self, from: $0) }
  }

  /// A platform's file from an earlier run or this one, or `nil` if it has none.
  public func readPlatformFile(slug: String) throws -> EncodedPlatformFile? {
    try read(platformURL(slug)).map(EncodedPlatformFile.init(data:))
  }

  public func write(_ file: EncodedPlatformFile) throws {
    try write(file.data, to: platformURL(file.file.slug))
  }

  /// Returns the bytes written, for the log.
  @discardableResult
  public func write(_ index: CatalogIndex) throws -> Data {
    let data = try CatalogCoding.makeEncoder().encode(index)
    try write(data, to: indexURL)
    return data
  }

  /// Returns the bytes written, for the log.
  @discardableResult
  public func write(_ searchIndex: SearchIndex) throws -> Data {
    let data = try CatalogCoding.makeEncoder().encode(searchIndex)
    try write(data, to: searchIndexURL)
    return data
  }

  private func read(_ url: URL) throws -> Data? {
    guard FileManager.default.fileExists(atPath: url.path(percentEncoded: false)) else {
      return nil
    }
    return try Data(contentsOf: url)
  }

  private func write(_ data: Data, to url: URL) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(),
      withIntermediateDirectories: true
    )
    try data.write(to: url, options: .atomic)
  }
}
