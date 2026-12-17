import CatalogFiles
import Foundation
import Testing

@testable import CatalogBuilder

struct CatalogDirectoryTests {
  static func makeDirectory() -> CatalogDirectory {
    CatalogDirectory(
      root: FileManager.default.temporaryDirectory.appending(path: "catalog-\(UUID().uuidString)")
    )
  }

  @Test func hasNoIndexOnAFirstRun() throws {
    #expect(try Self.makeDirectory().readIndex() == nil)
  }

  @Test func readsBackAPlatformFileByteForByte() throws {
    let directory = Self.makeDirectory()
    let encoded = try EncodedPlatformFile(CatalogAssemblerTests.nes)
    try directory.write(encoded)
    let read = try #require(try directory.readPlatformFile(slug: "nes"))
    #expect(read.data == encoded.data)
    #expect(read.file == CatalogAssemblerTests.nes)
    #expect(try directory.readPlatformFile(slug: "ps5") == nil)
  }

  @Test func readsBackTheIndexes() throws {
    let directory = Self.makeDirectory()
    let index = CatalogIndex(platforms: [])
    let searchIndex = CatalogAssembler.makeSearchIndex([CatalogAssemblerTests.nes])
    try directory.write(index)
    let searchData = try directory.write(searchIndex)
    #expect(try directory.readIndex() == index)
    #expect(try Data(contentsOf: directory.searchIndexURL) == searchData)
  }
}
