import CatalogFiles

/// One platform in `platforms.yml`.
public struct PlatformConfig: Decodable, Hashable, Sendable {
  public var igdbID: Int
  /// Permanent: the app stores it with the user's records. Also the file name.
  public var slug: String
  public var name: String
  public var manufacturer: String
  public var generation: Int?
  public var refresh: RefreshTier
  /// Whether to keep only North America and Worldwide releases. Defaults to true.
  public var regionFilter: Bool
  /// Drops games dated after this year; undated games are kept.
  public var lastYear: Int?

  public init(
    igdbID: Int,
    slug: String,
    name: String,
    manufacturer: String,
    generation: Int? = nil,
    refresh: RefreshTier,
    regionFilter: Bool = true,
    lastYear: Int? = nil
  ) {
    self.igdbID = igdbID
    self.slug = slug
    self.name = name
    self.manufacturer = manufacturer
    self.generation = generation
    self.refresh = refresh
    self.regionFilter = regionFilter
    self.lastYear = lastYear
  }

  enum CodingKeys: String, CodingKey {
    case igdbID, slug, name, manufacturer, generation, refresh, regionFilter, lastYear
  }

  // Written out only so a missing `regionFilter` means true.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    self.init(
      igdbID: try container.decode(Int.self, forKey: .igdbID),
      slug: try container.decode(String.self, forKey: .slug),
      name: try container.decode(String.self, forKey: .name),
      manufacturer: try container.decode(String.self, forKey: .manufacturer),
      generation: try container.decodeIfPresent(Int.self, forKey: .generation),
      refresh: try container.decode(RefreshTier.self, forKey: .refresh),
      regionFilter: try container.decodeIfPresent(Bool.self, forKey: .regionFilter) ?? true,
      lastYear: try container.decodeIfPresent(Int.self, forKey: .lastYear)
    )
  }

  /// Whether `slug` is safe as a file name: nonempty, only a-z, 0-9 and '-'.
  public static func isValidSlug(_ slug: String) -> Bool {
    let allowed = Set("abcdefghijklmnopqrstuvwxyz0123456789-")
    return !slug.isEmpty && slug.allSatisfy(allowed.contains)
  }
}
