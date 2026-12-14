import CatalogFiles
import Foundation

extension ReleaseDate {
  /// The date as precisely as IGDB knows it, or `nil` if it's TBD or
  /// invalid.
  ///
  /// `date_format` decides how much of the date to keep, because a
  /// year-only date still has a full timestamp (often December 31). A
  /// quarter becomes just its year: `ReleaseDate` has no quarters, and a
  /// month would claim more than IGDB knows. With no (or an unknown)
  /// format, whatever is known is used.
  init?(igdb releaseDate: IGDBReleaseDate) {
    let (year, month, day) = Self.components(of: releaseDate)
    guard let year else { return nil }
    switch releaseDate.dateFormat.flatMap(IGDBDateFormat.init(rawValue:)) {
    case .yearMonthDay:
      self.init(year: year, month: month, day: day)
    case .yearMonth:
      self.init(year: year, month: month)
    case .year, .quarter1, .quarter2, .quarter3, .quarter4:
      self.init(year: year)
    case .toBeDetermined:
      return nil
    case nil:
      self.init(year: year, month: month, day: month == nil ? nil : day)
    }
  }

  /// Year, month and day from `date`, read in UTC: IGDB stores midnight
  /// UTC of the release day (checked on 1,000 NES and PS5 rows). Without a
  /// `date`, the year and month from `y`/`m`, and no day.
  private static func components(of releaseDate: IGDBReleaseDate) -> (Int?, Int?, Int?) {
    guard let timestamp = releaseDate.date else {
      return (releaseDate.year, releaseDate.month, nil)
    }
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
    let parts = calendar.dateComponents([.year, .month, .day], from: date)
    return (parts.year, parts.month, parts.day)
  }
}
