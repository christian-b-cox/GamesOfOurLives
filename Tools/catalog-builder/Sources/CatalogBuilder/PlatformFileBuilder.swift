import CatalogFiles

/// Builds one platform's games file from IGDB.
public enum PlatformFileBuilder {
  /// Fetches the platform's US release dates and turns them into a file.
  public static func build(
    platformID: Int,
    slug: String,
    client: IGDBClient
  ) async throws -> PlatformFile {
    let releaseDates = try await client.fetchAll(
      IGDBReleaseDate.self,
      from: PlatformReleaseQuery.endpoint,
      fields: PlatformReleaseQuery.fields,
      filter: PlatformReleaseQuery.filter(platformID: platformID)
    )
    return makePlatformFile(slug: slug, releaseDates: releaseDates)
  }

  /// One entry per game, sorted by `igdbID`, so the output is byte-stable.
  ///
  /// A game often has several US release dates on one platform (a
  /// re-release, or both North America and Worldwide); it gets the
  /// earliest. A less precise date counts as earlier ("2027" before
  /// "2027-03-14"), as `ReleaseDate` sorts. Genres are sorted, for the
  /// same stability.
  static func makePlatformFile(slug: String, releaseDates: [IGDBReleaseDate]) -> PlatformFile {
    var gamesByID: [Int: GameEntry] = [:]
    for releaseDate in releaseDates {
      guard let game = releaseDate.game, let title = game.name else { continue }
      if let status = game.gameStatus, IGDBGameStatus.excluded.contains(status) {
        continue
      }
      let date = ReleaseDate(igdb: releaseDate)
      if var entry = gamesByID[game.id] {
        entry.usReleaseDate = [entry.usReleaseDate, date].compactMap(\.self).min()
        gamesByID[game.id] = entry
      } else {
        gamesByID[game.id] = GameEntry(
          igdbID: game.id,
          title: title,
          usReleaseDate: date,
          genres: Set((game.genres ?? []).compactMap(\.name)).sorted(),
          coverImageID: game.cover?.imageID
        )
      }
    }
    let games = gamesByID.values.sorted { $0.igdbID < $1.igdbID }
    return PlatformFile(slug: slug, games: games)
  }
}
