import ArgumentParser

@main
struct CatalogBuilderCommand: AsyncParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "catalog-builder",
    abstract: "Builds the GamesOfOurLives catalog JSON from IGDB.",
    discussion: """
      Reads the Twitch app credentials from the TWITCH_CLIENT_ID and \
      TWITCH_CLIENT_SECRET environment variables.
      """,
    subcommands: [PlatformCommand.self, LookupsCommand.self, QueryCommand.self]
  )
}
