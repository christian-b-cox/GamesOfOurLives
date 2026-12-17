/// Finds a game's place in a ranked list by asking "which is better?" about log₂(n) times.
///
/// It stores the answers, not the range they narrowed the search to. `nextStep(in:)` works out the
/// range again from the list as it is now, so a session can be saved, then resumed after the list
/// has changed:
/// - An answer about a game that was removed no longer counts.
/// - A game that was added is asked about if it falls inside the range.
/// - If a reorder makes two answers contradict each other, the newer one counts.
public nonisolated struct HeadToHead: Hashable, Codable, Sendable {
  public struct Answer: Hashable, Codable, Sendable {
    public var opponent: GameKey
    /// Whether the game being placed is better than `opponent`.
    public var won: Bool

    public init(opponent: GameKey, won: Bool) {
      self.opponent = opponent
      self.won = won
    }
  }

  public enum Step: Hashable, Sendable {
    /// Ask whether the game is better than this one.
    case compare(GameKey)
    /// Done: the game goes at this offset in the list that was passed in. It works as the index for
    /// `Ranking.insert`, or as the destination for `Ranking.move` if the game is already listed.
    case place(Int)
  }

  /// The game being placed.
  public let game: GameKey
  /// Oldest first.
  public private(set) var answers: [Answer] = []

  public init(game: GameKey) {
    self.game = game
  }

  public mutating func record(_ answer: Answer) {
    answers.append(answer)
  }

  /// Takes back the latest answer. Does nothing if there isn't one.
  public mutating func undo() {
    _ = answers.popLast()
  }

  /// What to do next, given the list's current order, best first.
  ///
  /// `ranked` may include the game itself, which is skipped. Leave out other games that are still
  /// waiting to be placed, because their positions don't mean anything yet.
  public func nextStep(in ranked: [GameKey]) -> Step {
    let opponents = ranked.filter { $0 != game }

    // The game belongs somewhere in lower...upper. Going from newest to oldest, an answer that
    // falls outside the range is either already implied or contradicts a newer one, so it's
    // skipped. That also means every opponent already asked about ends up outside the range, and
    // is never asked about again.
    var lower = 0
    var upper = opponents.count
    for answer in answers.reversed() {
      guard
        let index = opponents.firstIndex(of: answer.opponent), (lower..<upper).contains(index)
      else { continue }
      if answer.won { upper = index } else { lower = index + 1 }
    }

    if lower < upper { return .compare(opponents[(lower + upper) / 2]) }
    // Count the game itself if it's listed above its new place, as `.onMove` offsets do.
    if let current = ranked.firstIndex(of: game), current < lower { return .place(lower + 1) }
    return .place(lower)
  }
}
