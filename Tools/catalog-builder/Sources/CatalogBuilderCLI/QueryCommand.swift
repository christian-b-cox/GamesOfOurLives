import ArgumentParser
import CatalogBuilder

struct QueryCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "query",
    abstract: "Runs one Apicalypse query and prints the JSON, for exploring IGDB."
  )

  @Argument(help: "The endpoint, e.g. games.")
  var endpoint: String

  @Argument(help: "The query, e.g. 'fields name; limit 5;'.")
  var query: String

  func run() async throws {
    let client = try await IGDBClient.authenticated()
    let data = try await client.post(endpoint, query: query)
    print(String(decoding: data, as: UTF8.self))
  }
}
