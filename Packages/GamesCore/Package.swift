// swift-tools-version: 6.2
import PackageDescription

let package = Package(
  name: "GamesCore",
  platforms: [.iOS("27.2"), .macOS("27.0")],
  products: [
    .library(name: "GamesCore", targets: ["GamesCore"]),
  ],
  targets: [
    .target(
      name: "GamesCore",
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
