import CatalogFiles

/// The log line for one built platform.
public enum BuildReport {
  /// For example: `nes: 1130 games (71 undated), 151204 bytes, Played score on 64%, 3 scores
  /// changed`. "Changed" counts games in both this file and `previous` whose score differs; on a
  /// first run there's no previous file, and that part is left out.
  public static func line(for encoded: EncodedPlatformFile, previous: PlatformFile?) -> String {
    let games = encoded.file.games
    let undated = games.count { $0.usReleaseDate == nil }
    let scored = games.count { $0.popularity != nil }
    let percent = games.isEmpty ? 0 : scored * 100 / games.count
    var line = "\(encoded.file.slug): \(games.count) games (\(undated) undated), "
    line += "\(encoded.data.count) bytes, Played score on \(percent)%"
    if let previous {
      var oldScores: [Int: Int?] = [:]
      for game in previous.games {
        oldScores[game.igdbID] = game.popularity
      }
      let changed = games.count { game in
        oldScores[game.igdbID].map { $0 != game.popularity } ?? false
      }
      line += ", \(changed) scores changed"
    }
    return line
  }
}
