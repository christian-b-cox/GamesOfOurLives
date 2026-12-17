import CatalogFiles
import Foundation

/// Turns platform files into `index.json` and `search-index.json`. Pure, so tests need no files.
public enum CatalogAssembler {
  /// One entry per configured platform, sorted by igdbID so the output is byte-stable.
  ///
  /// `files` holds each platform's file by slug; a platform with none gets `file: nil`. A file
  /// whose hash matches `previous` keeps its `updatedAt`, so a run that changes nothing writes the
  /// same bytes, and publishing can be just "commit if anything changed". A new or changed file
  /// gets `now`.
  public static func makeIndex(
    config: CatalogConfig,
    files: [String: EncodedPlatformFile],
    previous: CatalogIndex?,
    now: Date
  ) -> CatalogIndex {
    var previousInfo: [String: PlatformFileInfo] = [:]
    for entry in previous?.platforms ?? [] {
      previousInfo[entry.slug] = entry.file
    }
    let entries = config.platforms.map { platform in
      let info = files[platform.slug].map { encoded in
        let hash = ContentHash.sha256(encoded.data)
        let old = previousInfo[platform.slug]
        return PlatformFileInfo(
          gameCount: encoded.file.games.count,
          contentHash: hash,
          updatedAt: old?.contentHash == hash ? old?.updatedAt ?? now : now
        )
      }
      return PlatformEntry(
        igdbID: platform.igdbID,
        slug: platform.slug,
        name: platform.name,
        manufacturer: platform.manufacturer,
        generation: platform.generation,
        refresh: platform.refresh,
        file: info
      )
    }
    return CatalogIndex(platforms: entries.sorted { $0.igdbID < $1.igdbID })
  }

  /// One entry per game across `files`, sorted by igdbID.
  ///
  /// `year` is the earliest release year on any platform; platforms and genres are merged and
  /// sorted. Title, cover and popularity are the game's own, so they come from the first file that
  /// has the game; callers pass files in config order, which keeps that choice stable.
  public static func makeSearchIndex(_ files: [PlatformFile]) -> SearchIndex {
    var entries: [Int: SearchEntry] = [:]
    for file in files {
      for game in file.games {
        var entry =
          entries[game.igdbID]
          ?? SearchEntry(
            igdbID: game.igdbID,
            title: game.title,
            year: nil,
            platforms: [],
            genres: [],
            coverImageID: game.coverImageID,
            popularity: game.popularity
          )
        entry.year = [entry.year, game.usReleaseDate?.year].compactMap(\.self).min()
        entry.platforms = Set(entry.platforms + [file.slug]).sorted()
        entry.genres = Set(entry.genres + game.genres).sorted()
        entries[game.igdbID] = entry
      }
    }
    return SearchIndex(games: entries.values.sorted { $0.igdbID < $1.igdbID })
  }
}
