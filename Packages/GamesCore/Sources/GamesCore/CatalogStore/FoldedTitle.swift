import Foundation

/// A title reduced to what search compares: lowercase words without accents or punctuation.
///
/// Apostrophes and periods are dropped ("Assassin's" is `assassins`), `&` becomes `and`, and any
/// other punctuation separates words ("Spider-Man" is `spider man`). The words are UTF-8 bytes,
/// since comparing `String`s costs far more and a search compares 50,000 titles.
nonisolated struct FoldedTitle: Equatable, Sendable {
  private(set) var words: [[UInt8]] = []

  init(_ title: String) {
    let folded = title.folding(
      options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
    var word: [UInt8] = []
    for character in folded.replacing("&", with: " and ") {
      if character.isLetter || character.isNumber {
        word.append(contentsOf: character.utf8)
      } else if !"'’.".contains(character), !word.isEmpty {
        words.append(word)
        word = []
      }
    }
    if !word.isEmpty { words.append(word) }
  }
}
