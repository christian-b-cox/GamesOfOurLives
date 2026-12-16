// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "catalog-builder",
  // Matches CatalogFiles' macOS minimum. Ignored on Linux, where CI and the
  // scheduled workflow run it.
  platforms: [.macOS("27.0")],
  products: [
    .executable(name: "catalog-builder", targets: ["CatalogBuilderCLI"]),
  ],
  dependencies: [
    .package(path: "../../Packages/CatalogFiles"),
    .package(url: "https://github.com/apple/swift-argument-parser", from: "1.8.2"),
  ],
  targets: [
    // All the logic, so tests can drive it with canned IGDB responses and no
    // network access. No MainActor default isolation, as in CatalogFiles.
    .target(name: "CatalogBuilder", dependencies: ["CatalogFiles"]),
    // A thin command-line layer: argument parsing, file writing, output.
    .executableTarget(
      name: "CatalogBuilderCLI",
      dependencies: [
        "CatalogBuilder",
        "CatalogFiles",
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ]
    ),
    .testTarget(
      name: "CatalogBuilderTests",
      dependencies: ["CatalogBuilder", "CatalogFiles"]
    ),
  ],
  swiftLanguageModes: [.v6]
)
