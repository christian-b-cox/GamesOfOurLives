import ArgumentParser
import CatalogBuilder

struct LookupsCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "lookups",
    abstract: "Prints IGDB's lookup tables, to check the ids the builder uses.",
    discussion: """
      The builder uses fixed ids for date formats, regions, game types and \
      game statuses. IGDB documents them as unchanged from its old enums; \
      this prints the tables so they can be checked.
      """
  )

  func run() async throws {
    let client = try await IGDBClient.authenticated()
    let tables = ["date_formats", "release_date_regions", "game_types", "game_statuses"]
    for table in tables {
      let data = try await client.post(table, query: "fields *; sort id asc; limit 500;")
      print("\(table):")
      print(String(decoding: data, as: UTF8.self))
    }
  }
}
