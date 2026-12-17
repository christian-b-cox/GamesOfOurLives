import Foundation
import Testing

@testable import CatalogBuilder

struct ContentHashTests {
  @Test func matchesTheStandardTestVector() {
    #expect(
      ContentHash.sha256(Data("abc".utf8))
        == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
    )
  }
}
