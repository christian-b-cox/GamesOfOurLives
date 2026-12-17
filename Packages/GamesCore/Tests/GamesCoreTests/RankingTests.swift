import Foundation
import Testing

@testable import GamesCore

struct RankingTests {
  // MARK: Inserting

  @Test func insertsAtEitherEndAndBetween() {
    #expect(Ranking.insert(at: 0, into: []).positions == [1])
    #expect(Ranking.insert(at: 0, into: [1, 2]).positions == [0])
    #expect(Ranking.insert(at: 1, into: [1, 2]).positions == [1.5])
    #expect(Ranking.insert(at: 2, into: [1, 2]).positions == [3])
  }

  @Test(arguments: 0...3)
  func insertsSeveralInOrder(at index: Int) {
    let positions = [1.0, 2, 3]
    let insertion = Ranking.insert(4, at: index, into: positions)
    #expect(insertion.changes.isEmpty)
    let result = positions[..<index] + insertion.positions + positions[index...]
    #expect(isStrictlyIncreasing(result))
  }

  @Test func insertingNothingChangesNothing() {
    let insertion = Ranking.insert(0, at: 1, into: [1, 1])
    #expect(insertion == Ranking.Insertion(positions: [], changes: [:]))
  }

  @Test func insertingBetweenTiedEntriesRenormalizes() {
    let insertion = Ranking.insert(at: 2, into: [1, 5, 5, 9])
    #expect(insertion.positions == [3])
    // The first entry is already at its normal position, so it isn't written.
    #expect(insertion.changes == [1: 2, 2: 4, 3: 5])
  }

  @Test func insertingBesideTiedEntriesWritesNothingElse() {
    #expect(Ranking.insert(at: 1, into: [1, 5, 5]).changes.isEmpty)
    #expect(Ranking.insert(at: 3, into: [1, 5, 5]).changes.isEmpty)
  }

  /// Always inserting at #100 halves the same gap until no `Double` is left in it.
  @Test func renormalizesOnlyWhenPrecisionRunsOut() {
    var positions = (1...100).map(Double.init)
    var insertsBeforeRenormalizing = 0
    while true {
      let insertion = Ranking.insert(at: 99, into: positions)
      apply(insertion.changes, to: &positions)
      positions.insert(contentsOf: insertion.positions, at: 99)
      #expect(isStrictlyIncreasing(positions))
      guard insertion.changes.isEmpty else { break }
      insertsBeforeRenormalizing += 1
    }
    // Positions from 64 to 128 are 2⁻⁴⁶ apart, so a gap of 1 can be halved 46 times.
    #expect(insertsBeforeRenormalizing == 46)
    #expect(positions == (1...positions.count).map(Double.init))
  }

  // MARK: Moving

  /// Every move of one or two entries in a list of five gives the order `.onMove` expects.
  @Test func movesMatchOnMove() {
    let positions = [1.0, 2, 3, 4, 5]
    for first in 0..<5 {
      for second in first..<5 {
        let source: IndexSet = [first, second]
        for destination in 0...5 {
          let changes = Ranking.move(positions, from: source, to: destination)
          let expected = onMove(Array(0..<5), from: source, to: destination)
          #expect(order(of: positions, applying: changes) == expected)
          #expect(changes.count == (expected == Array(0..<5) ? 0 : source.count))
        }
      }
    }
  }

  @Test func movingBetweenTiedEntriesRenormalizes() {
    let positions = [1.0, 5, 5, 9]
    let changes = Ranking.move(positions, from: [3], to: 2)
    #expect(changes == [1: 2, 3: 3, 2: 4])
    #expect(order(of: positions, applying: changes) == [0, 1, 3, 2])
  }

  @Test(arguments: [
    (from: 0, rank: 3, expected: [1, 2, 0, 3]),
    (from: 3, rank: 1, expected: [3, 0, 1, 2]),
    (from: 1, rank: 2, expected: [0, 1, 2, 3]),
    (from: 1, rank: 99, expected: [0, 2, 3, 1]),
    (from: 1, rank: 0, expected: [1, 0, 2, 3]),
  ])
  func movesToRank(from index: Int, rank: Int, expected: [Int]) {
    let positions = [1.0, 2, 3, 4]
    let changes = Ranking.move(positions, from: index, toRank: rank)
    #expect(order(of: positions, applying: changes) == expected)
  }

  // MARK: Sorting

  @Test func tiesSortByGameKeyWhateverOrderTheyArriveIn() {
    let keys = [
      Ranking.SortKey(position: 1, gameKey: "igdb:9"),
      Ranking.SortKey(position: 1.5, gameKey: "igdb:10"),
      Ranking.SortKey(position: 1.5, gameKey: "igdb:7"),
      Ranking.SortKey(position: 2, gameKey: "igdb:1"),
    ]
    #expect(keys.reversed().sorted() == keys)
    #expect([keys[2], keys[0], keys[3], keys[1]].sorted() == keys)
  }

  // MARK: Helpers

  private func isStrictlyIncreasing(_ positions: some Collection<Double>) -> Bool {
    zip(positions, positions.dropFirst()).allSatisfy(<)
  }

  private func apply(_ changes: Ranking.Changes, to positions: inout [Double]) {
    for (index, position) in changes { positions[index] = position }
  }

  /// The original indices, in the order the new positions put them.
  private func order(of positions: [Double], applying changes: Ranking.Changes) -> [Int] {
    var positions = positions
    apply(changes, to: &positions)
    return positions.indices.sorted { positions[$0] < positions[$1] }
  }

  /// What SwiftUI's `move(fromOffsets:toOffset:)` does, without importing SwiftUI.
  private func onMove(_ items: [Int], from source: IndexSet, to destination: Int) -> [Int] {
    items[..<destination].filter { !source.contains($0) }
      + source
      + items[destination...].filter { !source.contains($0) }
  }
}
