/// A calendar date that may be known only to the year or month:
/// `"2027"`, `"2027-03"` or `"2027-03-14"`.
///
/// Not a `Date`: IGDB often knows only the year or month, and a release
/// day is the same day in every time zone.
public struct ReleaseDate: Hashable, Sendable {
  public let year: Int
  public let month: Int?
  public let day: Int?

  /// Fails for impossible dates (month 13, February 30) or a day without a
  /// month.
  public init?(year: Int, month: Int? = nil, day: Int? = nil) {
    guard (1...9999).contains(year) else { return nil }
    if let month, !(1...12).contains(month) { return nil }
    if let day {
      guard let month, (1...Self.daysIn(month: month, year: year)).contains(day) else {
        return nil
      }
    }
    self.year = year
    self.month = month
    self.day = day
  }

  private static func daysIn(month: Int, year: Int) -> Int {
    switch month {
    case 2:
      let isLeapYear = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
      return isLeapYear ? 29 : 28
    case 4, 6, 9, 11:
      return 30
    default:
      return 31
    }
  }
}

extension ReleaseDate: LosslessStringConvertible {
  /// Parses only the canonical form (zero-padded ASCII digits), so each
  /// date has exactly one spelling.
  public init?(_ description: String) {
    let parts = description.split(separator: "-", omittingEmptySubsequences: false)
    let widths = [4, 2, 2]
    guard (1...3).contains(parts.count) else { return nil }
    var numbers: [Int] = []
    for (part, width) in zip(parts, widths) {
      guard part.count == width,
        part.allSatisfy({ ("0"..."9").contains($0) }),
        let number = Int(part)
      else { return nil }
      numbers.append(number)
    }
    self.init(
      year: numbers[0],
      month: numbers.count > 1 ? numbers[1] : nil,
      day: numbers.count > 2 ? numbers[2] : nil
    )
  }

  public var description: String {
    var text = Self.padded(year, to: 4)
    if let month { text += "-" + Self.padded(month, to: 2) }
    if let day { text += "-" + Self.padded(day, to: 2) }
    return text
  }

  private static func padded(_ value: Int, to width: Int) -> String {
    let digits = String(value)
    return String(repeating: "0", count: max(0, width - digits.count)) + digits
  }
}

extension ReleaseDate: Comparable {
  /// Less precise dates sort first: "2027" < "2027-01" < "2027-01-01".
  public static func < (lhs: ReleaseDate, rhs: ReleaseDate) -> Bool {
    (lhs.year, lhs.month ?? 0, lhs.day ?? 0) < (rhs.year, rhs.month ?? 0, rhs.day ?? 0)
  }
}

extension ReleaseDate: Codable {
  public init(from decoder: any Decoder) throws {
    let container = try decoder.singleValueContainer()
    let text = try container.decode(String.self)
    guard let date = ReleaseDate(text) else {
      throw DecodingError.dataCorruptedError(
        in: container,
        debugDescription: "Invalid release date: \(text)"
      )
    }
    self = date
  }

  public func encode(to encoder: any Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(description)
  }
}
