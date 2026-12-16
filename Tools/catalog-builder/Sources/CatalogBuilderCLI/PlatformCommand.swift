import ArgumentParser
import CatalogBuilder
import CatalogFiles
import Foundation

struct PlatformCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "platform",
    abstract: "Builds one platform's games file."
  )

  @Option(name: .customLong("igdb-id"), help: "The platform's IGDB id, e.g. 18 for NES.")
  var igdbID: Int

  @Option(help: "The platform's slug, also the file name, e.g. nes.")
  var slug: String

  @Option(help: "The directory to write v1/platforms/<slug>.json into.")
  var output = "build/catalog"

  func validate() throws {
    // The slug becomes a file name, so nothing that could leave the folder.
    let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789-")
    guard !slug.isEmpty, slug.allSatisfy(allowed.contains) else {
      throw ValidationError("--slug may contain only a-z, 0-9 and '-'.")
    }
  }

  func run() async throws {
    let client = try await IGDBClient.authenticated()
    let file = try await PlatformFileBuilder.build(platformID: igdbID, slug: slug, client: client)
    let data = try CatalogCoding.makeEncoder().encode(file)
    let directory = URL(filePath: output).appending(path: "v1/platforms")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let fileURL = directory.appending(path: "\(slug).json")
    try data.write(to: fileURL, options: .atomic)
    let path = fileURL.path(percentEncoded: false)
    print("\(slug): \(file.games.count) games, \(data.count) bytes -> \(path)")
  }
}
