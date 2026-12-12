// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "GamesCore",
  platforms: [.iOS("27.2"), .macOS("27.0")],
  products: [
    .library(name: "GamesCore", targets: ["GamesCore"]),
  ],
  dependencies: [
    .package(path: "../CatalogFiles"),
  ],
  targets: [
    .target(
      name: "GamesCore",
      dependencies: [
        .product(name: "CatalogFiles", package: "CatalogFiles"),
      ],
      swiftSettings: [
        .defaultIsolation(MainActor.self),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableUpcomingFeature("InferIsolatedConformances"),
      ]
    ),
    .testTarget(name: "GamesCoreTests", dependencies: ["GamesCore"]),
  ],
  swiftLanguageModes: [.v6]
)
