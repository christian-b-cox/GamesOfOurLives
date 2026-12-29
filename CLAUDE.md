# GamesOfOurLives

SwiftUI iPhone app for building ranked game lists (chiefly a Top 100). The full design and the PR-by-PR checklist are in `docs/PLAN.md`. Read it before starting work and tick its checklist in the PR that completes an item.

## Workflow
- One work unit = one branch + one PR (`gh pr create`). Never commit to `main` directly, and never merge PRs; the user merges.
- Keep PRs small; follow the numbered list in `docs/PLAN.md`.
- The owner is an experienced Apple developer using this project to learn. Explain *why* for non-obvious choices in PR descriptions.

## Project facts
- Xcode 27.2, iOS 27.2 deployment target, iPhone only.
- The project file is Xcode 27's JSON-style `GamesOfOurLives.xcodeproj/project.xcproj` (not `project.pbxproj`). Make small, careful edits there and build afterwards. Prefer having the user toggle capabilities in Xcode.
- Swift 6 language mode, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, approachable concurrency on.
- Tests use Swift Testing (`import Testing`), not XCTest, except the UI tests in `GamesOfOurLivesUITests`: Swift Testing can't run those. They launch the app with `UI_TEST_RUN`, which gives it its own stores.
- Format Swift with swift-format (`.swift-format`: 2-space indent, 100-column lines). Enable the pre-commit hook once per clone: `git config core.hooksPath .githooks`.
- `GamesCore` uses MainActor default isolation; mark pure value/logic types *and each of their extensions* `nonisolated`.
- `CatalogFiles` is the exception: no MainActor default (plain data shared with the Linux builder and background importers), Foundation only, so it builds on Linux.
- Persistence: SwiftData with two containers: a catalog cache (not synced) and the user store (CloudKit private DB). Views read the user store with `@Query` and the catalog with `ResultsObserver` on `\.catalogContainer`, so no screen switches containers. CloudKit model rules: no `.unique`, every property defaulted or optional, optional relationships with inverses.
- Monorepo: the app, `Packages/GamesCore`, `Packages/CatalogFiles` (the JSON contract shared by the app and the builder), and `Tools/catalog-builder` (IGDB → JSON). Catalog data is published only to the `gh-pages` branch (served by GitHub Pages), never committed to `main`.
- IGDB credentials live only in the `igdb` GitHub environment (restricted to `main`). Never put them in code, logs or `run:` interpolation; see "Workflow security" in `docs/PLAN.md`.

## Commands
Open `GamesOfOurLives.xcworkspace` (not the `.xcodeproj`): it includes the local packages, so their tests run from the app scheme.
- Build: `xcodebuild -workspace GamesOfOurLives.xcworkspace -scheme GamesOfOurLives -destination 'generic/platform=iOS Simulator' build`
- Test: `xcodebuild -workspace GamesOfOurLives.xcworkspace -scheme GamesOfOurLives -destination 'platform=iOS Simulator,name=iPhone 16,OS=27.2' test`
- Package tests only (fast, on the Mac): `swift test --package-path Packages/GamesCore` (or `Packages/CatalogFiles`), or in Xcode the package's test scheme (e.g. `GamesCoreTests`) on My Mac.
