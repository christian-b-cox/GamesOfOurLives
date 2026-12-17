import CatalogFiles
import Foundation

/// A platform file with its encoded bytes, which are what get hashed and written.
public struct EncodedPlatformFile: Sendable {
  public let file: PlatformFile
  public let data: Data

  public init(_ file: PlatformFile) throws {
    self.file = file
    self.data = try CatalogCoding.makeEncoder().encode(file)
  }

  public init(data: Data) throws {
    self.file = try CatalogCoding.makeDecoder().decode(PlatformFile.self, from: data)
    self.data = data
  }
}
