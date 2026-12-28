import Foundation

/// A manufacturer's platforms, as a section of the Platforms tab.
public nonisolated struct PlatformSection: Identifiable {
  public let manufacturer: String
  public let platforms: [CatalogPlatform]

  public var id: String { manufacturer }

  /// Groups platforms by manufacturer. Manufacturers with the most platforms come first, and each
  /// one's platforms go from the oldest generation to the newest.
  public static func sections(of platforms: [CatalogPlatform]) -> [PlatformSection] {
    Dictionary(grouping: platforms, by: \.manufacturer)
      .map { PlatformSection(manufacturer: $0, platforms: $1.sorted(by: isOrderedBefore)) }
      .sorted { lhs, rhs in
        if lhs.platforms.count != rhs.platforms.count {
          return lhs.platforms.count > rhs.platforms.count
        }
        return lhs.manufacturer < rhs.manufacturer
      }
  }

  /// The order of platforms in a section.
  private static func isOrderedBefore(_ lhs: CatalogPlatform, _ rhs: CatalogPlatform) -> Bool {
    (lhs.generation ?? 0, lhs.name) < (rhs.generation ?? 0, rhs.name)
  }
}

nonisolated extension CatalogPlatform {
  /// Whether the name or manufacturer contains the search text. Empty text matches everything.
  public func matches(_ searchText: String) -> Bool {
    let text = searchText.trimmingCharacters(in: .whitespaces)
    return text.isEmpty || name.localizedStandardContains(text)
      || manufacturer.localizedStandardContains(text)
  }
}
