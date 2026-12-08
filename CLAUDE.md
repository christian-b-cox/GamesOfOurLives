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
- Tests use Swift Testing (`import Testing`), not XCTest.
- Persistence: SwiftData with two configurations: a catalog cache (not synced) and the user store (CloudKit private DB). CloudKit model rules: no `.unique`, every property defaulted or optional, optional relationships with inverses.
- The catalog data comes from the separate public repo `christian-b-cox/games-catalog` (served by GitHub Pages).

## Commands
`xcode-select` points at CommandLineTools, so prefix xcodebuild with `DEVELOPER_DIR=/Applications/Xcode-27.2.0.app/Contents/Developer`.
- Build: `xcodebuild -project GamesOfOurLives.xcodeproj -scheme GamesOfOurLives -destination 'generic/platform=iOS Simulator' build`
