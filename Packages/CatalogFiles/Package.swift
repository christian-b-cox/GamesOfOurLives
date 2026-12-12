// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "CatalogFiles",
  platforms: [.iOS("27.2"), .macOS("27.0")],
  products: [
    .library(name: "CatalogFiles", targets: ["CatalogFiles"]),
  ],
  targets: [
    // Deliberately no MainActor default isolation: these are plain data
    // types shared with the Linux catalog builder and background importers.
    .target(name: "CatalogFiles"),
    .testTarget(name: "CatalogFilesTests", dependencies: ["CatalogFiles"]),
  ],
  swiftLanguageModes: [.v6]
)
