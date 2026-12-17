import Testing

@testable import CatalogBuilder

struct PopularityTests {
  @Test func scoresTenPointsPerFactorOfTen() {
    #expect(Popularity.score(playedShare: 0.004) == 76)
    #expect(Popularity.score(playedShare: 0.0004) == 66)
  }

  @Test func hasNoScoreForZeroOrLess() {
    #expect(Popularity.score(playedShare: 0) == nil)
    #expect(Popularity.score(playedShare: -1) == nil)
  }

  @Test func neverScoresBelowZero() {
    #expect(Popularity.score(playedShare: 1e-20) == 0)
  }
}
