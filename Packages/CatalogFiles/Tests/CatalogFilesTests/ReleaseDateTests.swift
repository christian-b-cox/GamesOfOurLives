import Foundation
import Testing
import CatalogFiles

struct ReleaseDateTests {
  @Test(arguments: [
    "2027", "2027-03", "2027-03-14", "2024-02-29", "2000-02-29", "1985-10-18",
  ])
  func roundTripsCanonicalStrings(_ text: String) throws {
    let date = try #require(ReleaseDate(text))
    #expect(date.description == text)
  }

  @Test(arguments: [
    "", "27", "02027", "2027-3", "2027-03-1", "2027-13", "2027-00",
    "2027-03-00", "2027-04-31", "2023-02-29", "1900-02-29", "0000", "+027",
    "2027-+3", "2027-03-14-01", "2027--03", "2027-", "Q3 2027", "２０２７",
  ])
  func rejectsMalformed(_ text: String) {
    #expect(ReleaseDate(text) == nil)
  }

  @Test func exposesComponents() throws {
    let date = try #require(ReleaseDate("2027-03"))
    #expect(date.year == 2027)
    #expect(date.month == 3)
    #expect(date.day == nil)
  }

  @Test func rejectsDayWithoutMonth() {
    #expect(ReleaseDate(year: 2027, day: 14) == nil)
  }

  @Test func sortsLessPreciseDatesFirst() throws {
    let dates = try ["2027-03-14", "2026", "2027", "2027-03"].map {
      try #require(ReleaseDate($0))
    }
    #expect(dates.sorted().map(\.description) == ["2026", "2027", "2027-03", "2027-03-14"])
  }

  @Test func encodesAsJSONString() throws {
    let date = try #require(ReleaseDate("2027-03"))
    let data = try CatalogCoding.makeEncoder().encode([date])
    #expect(String(decoding: data, as: UTF8.self) == #"["2027-03"]"#)
  }

  @Test func decodingInvalidStringThrows() {
    let data = Data(#"["2027-13"]"#.utf8)
    #expect(throws: DecodingError.self) {
      try CatalogCoding.makeDecoder().decode([ReleaseDate].self, from: data)
    }
  }
}
