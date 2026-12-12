import Foundation

/// The JSON settings both the builder and the app use, so they can't
/// disagree.
///
/// Factory functions rather than shared instances: `JSONEncoder` and
/// `JSONDecoder` aren't `Sendable`, so Swift 6 won't allow them in a
/// `static let`.
public enum CatalogCoding {
  public static func makeEncoder() -> JSONEncoder {
    let encoder = JSONEncoder()
    // Sorted keys make the output byte-for-byte stable, so a file's hash
    // changes only when its data does.
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    encoder.dateEncodingStrategy = .iso8601
    return encoder
  }

  public static func makeDecoder() -> JSONDecoder {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return decoder
  }
}
