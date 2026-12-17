import Foundation

/// Fractional positions for ranked lists.
///
/// Each entry stores a `Double`, and a list is its entries sorted by `SortKey`. An entry goes
/// between two others by taking a position between theirs, so a move writes one row and edits made
/// on two devices rarely touch the same record.
///
/// These functions know nothing about the models. They take the list's positions in displayed order
/// and return the positions to write, keyed by index into that array.
public nonisolated enum Ranking {
  /// Positions to write to existing entries, keyed by index into the `positions` passed in.
  public typealias Changes = [Int: Double]

  /// The order of a list: by position, then by game key.
  ///
  /// Two devices that insert in the same place choose the same position. Both entries keep it after
  /// they sync, and the game key, which is the same everywhere, decides which comes first.
  public struct SortKey: Hashable, Sendable {
    public var position: Double
    /// The raw string, so that an entry whose key this version can't parse still has a place.
    public var gameKey: String

    public init(position: Double, gameKey: String) {
      self.position = position
      self.gameKey = gameKey
    }
  }

  /// The result of `insert(_:at:into:)`.
  public struct Insertion: Equatable, Sendable {
    /// The new entries' positions, in order.
    public var positions: [Double]
    /// Existing entries to rewrite. Empty unless the list had to be renormalized.
    public var changes: Changes
  }

  /// Makes room for `count` new entries before `index`. Pass `positions.count` to append.
  public static func insert(
    _ count: Int = 1, at index: Int, into positions: [Double]
  ) -> Insertion {
    guard count > 0 else { return Insertion(positions: [], changes: [:]) }
    if let new = fit(count, at: index, in: positions) {
      return Insertion(positions: new, changes: [:])
    }
    // Renormalize, leaving ranks index + 1 through index + count for the new entries.
    var changes: Changes = [:]
    for (offset, old) in positions.enumerated() {
      let new = normalPosition(offset < index ? offset : offset + count)
      if new != old { changes[offset] = new }
    }
    return Insertion(positions: (index..<index + count).map(normalPosition), changes: changes)
  }

  /// Moves entries, taking the arguments of SwiftUI's `.onMove` unchanged: `destination` is an
  /// offset in the list as it was before the move. Returns no changes if the order stays the same.
  public static func move(
    _ positions: [Double], from source: IndexSet, to destination: Int
  ) -> Changes {
    let moving = Array(source)
    let staying = positions.indices.filter { !source.contains($0) }
    let index = destination - source.count(in: 0..<destination)
    let order = staying[..<index] + moving + staying[index...]
    guard !order.elementsEqual(positions.indices) else { return [:] }

    if let new = fit(moving.count, at: index, in: staying.map { positions[$0] }) {
      return Changes(uniqueKeysWithValues: zip(moving, new))
    }
    var changes: Changes = [:]
    for (rank, offset) in order.enumerated() where positions[offset] != normalPosition(rank) {
      changes[offset] = normalPosition(rank)
    }
    return changes
  }

  /// Moves one entry to a rank counted from 1, for "Move to #…". A rank past either end of the
  /// list means that end.
  public static func move(_ positions: [Double], from index: Int, toRank rank: Int) -> Changes {
    let target = min(max(rank, 1), positions.count) - 1
    // `.onMove` offsets count the moving entry, so moving down has to step over it.
    return move(positions, from: [index], to: target > index ? target + 1 : target)
  }

  /// `count` evenly spaced positions before `index`, or nil if they don't fit.
  ///
  /// They don't fit when the neighbors are tied, or so close that no `Double` is left between them.
  /// Checking the results directly catches both, with no minimum gap to choose: the smallest usable
  /// gap depends on how large the positions are.
  private static func fit(_ count: Int, at index: Int, in positions: [Double]) -> [Double]? {
    let before = index > 0 ? positions[index - 1] : nil
    let after = index < positions.count ? positions[index] : nil

    let new: [Double]
    switch (before, after) {
    case (nil, nil):
      new = (0..<count).map(normalPosition)
    case (let before?, nil):
      new = (1...count).map { before + Double($0) }
    case (nil, let after?):
      new = (1...count).map { after - Double(count + 1 - $0) }
    case (let before?, let after?):
      let step = (after - before) / Double(count + 1)
      new = (1...count).map { before + step * Double($0) }
    }

    let run = [before].compactMap(\.self) + new + [after].compactMap(\.self)
    return zip(run, run.dropFirst()).allSatisfy(<) ? new : nil
  }

  /// The position at a zero-based offset in a renormalized list: 1, 2, 3…
  ///
  /// A wider spacing wouldn't postpone renormalizing. A `Double` has 53 significant bits at any
  /// scale, so positions 1,024 apart can be halved as many times as positions 1 apart.
  private static func normalPosition(_ offset: Int) -> Double {
    Double(offset + 1)
  }
}

nonisolated extension Ranking.SortKey: Comparable {
  public static func < (lhs: Self, rhs: Self) -> Bool {
    (lhs.position, lhs.gameKey) < (rhs.position, rhs.gameKey)
  }
}
