/// What the user typed in a search, and how well titles match it.
///
/// A title matches if each word typed begins one of its words, in any order, so results show while
/// the user is typing. It also matches if it has the words run together or split differently:
/// "spiderman" finds Spider-Man, and "pac man" finds Pacman. A number matches its Roman numeral, so
/// "final fantasy 7" finds Final Fantasy VII. Misspellings and abbreviations don't match.
nonisolated struct TitleQuery: Sendable {
  /// How well a title matches. The raw value is added to the game's popularity, which is under 100,
  /// to rank it: an exact title beats everything, and starting with the query is worth a game being
  /// 10 times as widely played.
  enum Match: Int {
    case words = 0
    case start = 10
    case exact = 1000
  }

  private let words: [(typed: [UInt8], numeral: [UInt8]?)]
  private let joined: [UInt8]

  /// Nil if the text has no letters or digits.
  init?(_ text: String) {
    let folded = FoldedTitle(text).words
    guard !folded.isEmpty else { return nil }
    words = folded.map { ($0, Self.numerals[$0]) }
    joined = Array(folded.joined())
  }

  func match(_ title: FoldedTitle) -> Match? {
    let titleWords = title.words
    if titleWords.count >= words.count, zip(words, titleWords).allSatisfy({ matches($0, $1) }) {
      let isExact =
        titleWords.count == words.count
        && zip(words, titleWords).allSatisfy { $0.typed == $1 || $0.numeral == $1 }
      return isExact ? .exact : .start
    }
    for start in titleWords.indices {
      guard let isWholeRest = matchesJoined(titleWords[start...]) else { continue }
      if start > 0 { return .words }
      return isWholeRest ? .exact : .start
    }
    let hasEveryWord = words.allSatisfy { word in titleWords.contains { matches(word, $0) } }
    return hasEveryWord ? .words : nil
  }

  private func matches(_ word: (typed: [UInt8], numeral: [UInt8]?), _ titleWord: [UInt8]) -> Bool {
    titleWord.starts(with: word.typed) || titleWord == word.numeral
  }

  /// Whether the words, run together, begin with the query run together: nil if they don't, and
  /// otherwise whether that's all of them.
  private func matchesJoined(_ titleWords: ArraySlice<[UInt8]>) -> Bool? {
    var rest = joined[...]
    for word in titleWords {
      if rest.isEmpty { return false }
      if rest.count < word.count { return word.starts(with: rest) ? false : nil }
      guard rest.starts(with: word) else { return nil }
      rest = rest.dropFirst(word.count)
    }
    return rest.isEmpty ? true : nil
  }

  /// 2 to 20 as digits and as Roman numerals, each giving the other. 1 is left out because titles
  /// rarely number the first game, and "I" is usually a word. Above 20, what look like numerals
  /// aren't: "BMX XXX", "Wipeout XL".
  private static let numerals: [[UInt8]: [UInt8]] = {
    let tens = ["", "x", "xx"]
    let ones = ["", "i", "ii", "iii", "iv", "v", "vi", "vii", "viii", "ix"]
    var numerals: [[UInt8]: [UInt8]] = [:]
    for number in 2...20 {
      let digits = Array(String(number).utf8)
      let roman = Array((tens[number / 10] + ones[number % 10]).utf8)
      numerals[digits] = roman
      numerals[roman] = digits
    }
    return numerals
  }()
}
