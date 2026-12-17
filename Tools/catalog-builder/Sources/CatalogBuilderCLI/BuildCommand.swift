import ArgumentParser
import CatalogBuilder
import CatalogFiles
import Foundation

struct BuildCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "build",
    abstract: "Builds platform files, then v1/index.json and v1/search-index.json.",
    discussion: """
      Platforms not built in this run keep the files already in the output directory, and still \
      count toward the index and search index. Nothing is written until every selected platform \
      has built, so a failed run leaves the directory as it was.
      """
  )

  @Option(help: "all, daily, monthly, or slugs separated by commas, e.g. nes,ps5.")
  var platforms = "all"

  @Option(help: "The platforms config.")
  var config = "platforms.yml"

  @Option(help: "The catalog directory: read for earlier runs' files, then written to.")
  var output = "build/catalog"

  func run() async throws {
    let yaml = try String(contentsOf: URL(filePath: config), encoding: .utf8)
    let catalogConfig = try CatalogConfig(yaml: yaml)
    let selected = try PlatformSelection.select(platforms, from: catalogConfig)
    let directory = CatalogDirectory(root: URL(filePath: output))
    let previousIndex = try directory.readIndex()

    let client = try await IGDBClient.authenticated()
    let popularity = try await Popularity.fetchScores(client: client)
    print("Played scores: \(popularity.count) games")

    let built = try await Self.build(selected, popularity: popularity, client: client)
    for (platform, file) in built {
      let previous = try directory.readPlatformFile(slug: platform.slug)
      let encoded = try EncodedPlatformFile(file)
      try directory.write(encoded)
      print(BuildReport.line(for: encoded, previous: previous?.file))
    }

    var files: [String: EncodedPlatformFile] = [:]
    for platform in catalogConfig.platforms {
      files[platform.slug] = try directory.readPlatformFile(slug: platform.slug)
    }
    let index = CatalogAssembler.makeIndex(
      config: catalogConfig,
      files: files,
      previous: previousIndex,
      now: Date()
    )
    let searchIndex = CatalogAssembler.makeSearchIndex(
      catalogConfig.platforms.compactMap { files[$0.slug]?.file }
    )
    let indexData = try directory.write(index)
    let searchData = try directory.write(searchIndex)
    print("index.json: \(index.platforms.count) platforms, \(indexData.count) bytes")
    print("search-index.json: \(searchIndex.games.count) games, \(searchData.count) bytes")
    let unbuilt = index.platforms.filter { $0.file == nil }.map(\.slug)
    if !unbuilt.isEmpty {
      print("Not built yet: \(unbuilt.joined(separator: ", "))")
    }
  }

  /// Builds two platforms at a time, and returns them in the order given.
  ///
  /// One platform is a sequence of page requests, each waiting for the last, which leaves the
  /// client's 4-a-second slots partly idle. Two at once fill them, while staying far below IGDB's 8
  /// open requests; the shared client's rate limiter keeps the total at 4 a second.
  static func build(
    _ platforms: [PlatformConfig],
    popularity: [Int: Int],
    client: IGDBClient
  ) async throws -> [(PlatformConfig, PlatformFile)] {
    try await withThrowingTaskGroup(of: (Int, PlatformFile).self) { group in
      let buildOne: @Sendable (Int, PlatformConfig) async throws -> (Int, PlatformFile) = {
        offset, platform in
        let file = try await PlatformFileBuilder.build(
          platform,
          popularity: popularity,
          client: client
        )
        return (offset, file)
      }
      var pending = platforms.enumerated().makeIterator()
      for _ in 0..<2 {
        guard let next = pending.next() else { break }
        group.addTask { try await buildOne(next.offset, next.element) }
      }
      var files = [PlatformFile?](repeating: nil, count: platforms.count)
      while let (offset, file) = try await group.next() {
        files[offset] = file
        if let next = pending.next() {
          group.addTask { try await buildOne(next.offset, next.element) }
        }
      }
      return zip(platforms, files.map { $0! }).map { ($0, $1) }
    }
  }
}
