import CatalogFiles
import Testing

@testable import GamesCore

struct PlatformSectionTests {
  private func platform(_ name: String, _ manufacturer: String, _ generation: Int?)
    -> CatalogPlatform
  {
    CatalogPlatform(
      PlatformEntry(
        igdbID: 1, slug: name.lowercased(), name: name, manufacturer: manufacturer,
        generation: generation, refresh: .monthly, file: nil))
  }

  @Test func biggestManufacturersFirstThenByName() {
    let sections = PlatformSection.sections(of: [
      platform("CD-i", "Philips", 4), platform("Arcade", "Arcade", nil),
      platform("Genesis", "Sega", 4), platform("Saturn", "Sega", 5),
    ])
    #expect(sections.map(\.manufacturer) == ["Sega", "Arcade", "Philips"])
  }

  @Test func oldestGenerationFirstThenByName() {
    let sections = PlatformSection.sections(of: [
      platform("Nintendo 64", "Nintendo", 5), platform("Super NES", "Nintendo", 4),
      platform("Game Boy", "Nintendo", 4), platform("NES", "Nintendo", 3),
    ])
    #expect(
      sections.first?.platforms.map(\.name) == ["NES", "Game Boy", "Super NES", "Nintendo 64"])
  }

  @Test(arguments: [
    ("", true), ("  ", true), ("game b", true), ("NINTENDO", true), ("boy ", true), ("sega", false),
  ])
  func matches(searchText: String, expected: Bool) {
    #expect(platform("Game Boy", "Nintendo", 4).matches(searchText) == expected)
  }
}
