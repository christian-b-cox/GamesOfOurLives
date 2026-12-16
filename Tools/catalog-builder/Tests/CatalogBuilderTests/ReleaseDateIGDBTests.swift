import CatalogFiles
import Foundation
import Testing

@testable import CatalogBuilder

struct ReleaseDateIGDBTests {
  /// Midnight UTC of a day, as IGDB stores `date`.
  static func timestamp(_ y: Int, _ m: Int, _ d: Int) -> Int {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let date = calendar.date(from: DateComponents(year: y, month: m, day: d))!
    return Int(date.timeIntervalSince1970)
  }

  static func date(format: Int?, _ y: Int, _ m: Int, _ d: Int) -> String? {
    let row = IGDBReleaseDate(id: 1, dateFormat: format, date: timestamp(y, m, d))
    return ReleaseDate(igdb: row)?.description
  }

  @Test func fullDate() {
    #expect(Self.date(format: 0, 1985, 10, 18) == "1985-10-18")
  }

  /// Super Mario Bros.' North American NES row, as IGDB returns it.
  @Test func realIGDBRow() {
    let row = IGDBReleaseDate(id: 514_454, dateFormat: 0, date: 498_441_600, year: 1985, month: 10)
    #expect(ReleaseDate(igdb: row)?.description == "1985-10-18")
  }

  @Test func monthDropsTheDay() {
    #expect(Self.date(format: 1, 2027, 3, 31) == "2027-03")
  }

  @Test func yearDropsMonthAndDay() {
    #expect(Self.date(format: 2, 2027, 12, 31) == "2027")
  }

  @Test(arguments: [3, 4, 5, 6])
  func quarterBecomesItsYear(format: Int) {
    #expect(Self.date(format: format, 2027, 12, 31) == "2027")
  }

  @Test func toBeDeterminedIsNil() {
    #expect(Self.date(format: 7, 2027, 12, 31) == nil)
  }

  @Test func nothingKnownIsNil() {
    #expect(ReleaseDate(igdb: IGDBReleaseDate(id: 1, dateFormat: 0)) == nil)
  }

  @Test func withoutATimestampTheDayIsUnknown() {
    let row = IGDBReleaseDate(id: 1, dateFormat: 0, year: 2027, month: 3)
    #expect(ReleaseDate(igdb: row)?.description == "2027-03")
  }

  @Test(arguments: [nil, 99])
  func missingOrUnknownFormatUsesWhatIsKnown(format: Int?) {
    #expect(Self.date(format: format, 1990, 11, 21) == "1990-11-21")
    let yearOnly = IGDBReleaseDate(id: 1, dateFormat: format, year: 1990)
    #expect(ReleaseDate(igdb: yearOnly)?.description == "1990")
  }
}
