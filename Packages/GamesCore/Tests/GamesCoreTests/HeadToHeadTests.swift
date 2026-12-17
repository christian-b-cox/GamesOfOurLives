import Foundation
import Testing

@testable import GamesCore

struct HeadToHeadTests {
  private let newGame = GameKey.igdb(1000)

  /// Every place in every list of up to 130 games is found in at most ⌈log₂(n + 1)⌉ comparisons.
  /// No method can do better in the worst case, because there are n + 1 places to tell apart.
  @Test func findsEveryPlaceInLogarithmicComparisons() {
    for count in 0...130 {
      let ranked = games(count)
      let limit = Int(log2(Double(count + 1)).rounded(.up))
      for place in 0...count {
        var session = HeadToHead(game: newGame)
        #expect(finish(&session, in: ranked, place: place) == place)
        #expect(session.answers.count <= limit)
      }
    }
  }

  @Test func aTop100TakesAtMostSevenComparisons() {
    let counts = (0...100).map { place in
      var session = HeadToHead(game: newGame)
      _ = finish(&session, in: games(100), place: place)
      return session.answers.count
    }
    #expect(counts.max() == 7)
  }

  @Test func resumesAfterEncoding() throws {
    let ranked = games(100)
    var session = HeadToHead(game: newGame)
    answer(&session, in: ranked, place: 30)
    answer(&session, in: ranked, place: 30)

    let data = try JSONEncoder().encode(session)
    var resumed = try JSONDecoder().decode(HeadToHead.self, from: data)
    #expect(resumed == session)
    #expect(finish(&resumed, in: ranked, place: 30) == 30)
    #expect(resumed.answers.count <= 7)
  }

  @Test func undoAsksTheSameQuestionAgain() {
    let ranked = games(10)
    var session = HeadToHead(game: newGame)
    let first = session.nextStep(in: ranked)
    answer(&session, in: ranked, place: 3)
    #expect(session.nextStep(in: ranked) != first)
    session.undo()
    #expect(session.nextStep(in: ranked) == first)
    session.undo()
    #expect(session.answers.isEmpty)
  }

  // MARK: The list changed

  @Test func ignoresAnswersAboutRemovedGames() {
    var session = HeadToHead(game: newGame)
    session.record(.init(opponent: .igdb(2), won: false))
    session.record(.init(opponent: .igdb(3), won: true))
    #expect(session.nextStep(in: games(4)) == .place(2))
    // Without game 3, all that's known is that the new game is below game 2.
    #expect(session.nextStep(in: [.igdb(1), .igdb(2), .igdb(4)]) == .compare(.igdb(4)))
  }

  @Test func asksAboutGamesAddedInsideTheRange() {
    var session = HeadToHead(game: newGame)
    session.record(.init(opponent: .igdb(2), won: false))
    session.record(.init(opponent: .igdb(3), won: true))
    let inside: [GameKey] = [.igdb(1), .igdb(2), .igdb(50), .igdb(3)]
    #expect(session.nextStep(in: inside) == .compare(.igdb(50)))
    let outside: [GameKey] = [.igdb(50), .igdb(1), .igdb(2), .igdb(3)]
    #expect(session.nextStep(in: outside) == .place(3))
  }

  @Test func theNewerAnswerWinsWhenAReorderMakesThemContradict() {
    // Worse than 2, better than 3: then 3 is moved above 2.
    var session = HeadToHead(game: newGame)
    session.record(.init(opponent: .igdb(2), won: false))
    session.record(.init(opponent: .igdb(3), won: true))
    #expect(session.nextStep(in: [.igdb(3), .igdb(1), .igdb(2)]) == .place(0))
  }

  /// However the list is shuffled between questions, no game is asked about twice.
  @Test func neverAsksAboutTheSameGameTwice() {
    var generator = SeededGenerator(state: 1)
    for _ in 0..<200 {
      var ranked = games(20)
      var session = HeadToHead(game: newGame)
      var asked: Set<GameKey> = []
      while case .compare(let opponent) = session.nextStep(in: ranked) {
        #expect(asked.insert(opponent).inserted)
        guard asked.count <= ranked.count else { break }
        session.record(.init(opponent: opponent, won: Bool.random(using: &generator)))
        ranked.shuffle(using: &generator)
      }
    }
  }

  // MARK: The game is already listed

  /// The offset works as a `Ranking.move` destination, wherever the game starts.
  @Test func replacesAGameThatIsAlreadyListed() {
    let others = games(8)
    for start in 0...8 {
      var ranked = others
      ranked.insert(newGame, at: start)
      for place in 0...8 {
        var session = HeadToHead(game: newGame)
        let offset = finish(&session, in: ranked, place: place, among: others)
        var positions = ranked.indices.map { Double($0 + 1) }
        for (index, position) in Ranking.move(positions, from: [start], to: offset) {
          positions[index] = position
        }
        let result = ranked.indices.sorted { positions[$0] < positions[$1] }.map { ranked[$0] }
        #expect(result.firstIndex(of: newGame) == place)
      }
    }
  }

  // MARK: Helpers

  /// Games 1 through `count`, best first.
  private func games(_ count: Int) -> [GameKey] {
    (0..<count).map { .igdb($0 + 1) }
  }

  /// Answers the next question as if the new game belongs at `place` among `others`.
  @discardableResult
  private func answer(
    _ session: inout HeadToHead, in ranked: [GameKey], place: Int, among others: [GameKey]? = nil
  ) -> HeadToHead.Step {
    let step = session.nextStep(in: ranked)
    if case .compare(let opponent) = step, let index = (others ?? ranked).firstIndex(of: opponent) {
      session.record(.init(opponent: opponent, won: place <= index))
    }
    return step
  }

  /// Answers questions until the session has a place, and returns it.
  private func finish(
    _ session: inout HeadToHead, in ranked: [GameKey], place: Int, among others: [GameKey]? = nil
  ) -> Int {
    while true {
      if case .place(let offset) = answer(&session, in: ranked, place: place, among: others) {
        return offset
      }
    }
  }
}

/// SplitMix64, so that a failure can be reproduced.
private struct SeededGenerator: RandomNumberGenerator {
  var state: UInt64

  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var z = state
    z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
    return z ^ (z >> 31)
  }
}
