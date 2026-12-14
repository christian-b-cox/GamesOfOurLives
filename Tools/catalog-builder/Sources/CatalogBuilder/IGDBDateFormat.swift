/// Ids in IGDB's `date_formats` table: how precise a release date is.
///
/// IGDB moved its enums to tables and documented that "all current enum
/// values will remain the same", so these are the old `category` enum
/// values. Check them with `catalog-builder lookups`.
enum IGDBDateFormat: Int {
  case yearMonthDay = 0  // YYYYMMDD
  case yearMonth = 1  // YYYYMM
  case year = 2  // YYYY
  case quarter1 = 3  // YYYYQ1
  case quarter2 = 4
  case quarter3 = 5
  case quarter4 = 6
  case toBeDetermined = 7  // TBD
}
