import CatalogFiles

/// Builds one platform's games file from IGDB.
public enum PlatformFileBuilder {
  /// Fetches the platform's release dates and turns them into a file.
  ///
  /// - Parameter popularity: Scores by game id, from `Popularity.fetchScores`.
  public static func build(
    _ platform: PlatformConfig,
    popularity: [Int: Int],
    client: IGDBClient
  ) async throws -> PlatformFile {
    let releaseDates = try await client.fetchAll(
      IGDBReleaseDate.self,
      from: PlatformReleaseQuery.endpoint,
      fields: PlatformReleaseQuery.fields,
      filter: PlatformReleaseQuery.filter(
        platformID: platform.igdbID,
        regionFilter: platform.regionFilter
      )
    )
    return makePlatformFile(
      slug: platform.slug,
      releaseDates: releaseDates,
      lastYear: platform.lastYear,
      popularity: popularity
    )
  }

  /// One entry per game, sorted by `igdbID`, so the output is byte-stable.
  ///
  /// A game often has several US release dates on one platform (a
  /// re-release, or both North America and Worldwide); it gets the
  /// earliest. A less precise date counts as earlier ("2027" before
  /// "2027-03-14"), as `ReleaseDate` sorts. Genres are sorted, for the
  /// same stability.
  ///
  /// `lastYear` drops games first released after it; a re-release after it doesn't drop a game
  /// whose earliest date is in range. Undated games are kept.
  static func makePlatformFile(
    slug: String,
    releaseDates: [IGDBReleaseDate],
    lastYear: Int? = nil,
    popularity: [Int: Int] = [:]
  ) -> PlatformFile {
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
          coverImageID: game.cover?.imageID,
          popularity: popularity[game.id]
        )
      }
    }
    let games = gamesByID.values
      .filter { game in
        guard let lastYear, let year = game.usReleaseDate?.year else { return true }
        return year <= lastYear
      }
      .sorted { $0.igdbID < $1.igdbID }
    return PlatformFile(slug: slug, games: games)
  }
}
