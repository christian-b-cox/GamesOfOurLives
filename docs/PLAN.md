# GamesOfOurLives — Plan

## Context
An iPhone app (SwiftUI) for building a "Top 100 games of all time" list, and any other ranked list ("Top Action", "Top PS5"…). Workflow:
1. Browse any console (searchable picker; no required "consoles I owned" setup; ★ favorites pinned to the top) → go through every **US-released** game → mark *Not played / Played / Beaten*.
2. Arcade: IGDB has an Arcade platform (but sparse/unreliable US region data), so Arcade is **search-to-pick** from IGDB's arcade games (no region filter, not meant to be browsed end-to-end) plus memory-jogger prompts and freeform add.
3. A permanent **Library** of everything played, filterable by platform and beaten status.
4. Build **lists** from any game (catalog search, Library, or custom): drag-and-drop ranking, remove, optional size cap, plus an optional "head-to-head" ranking tool.
5. Work in 5-minute sessions; data must never be lost; it syncs via iCloud.

The repo today is a fresh template (`GamesOfOurLives/MyApp.swift`, `ContentView.swift`) targeting iOS 27.2 with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, Swift 5.0 language mode. The user is an experienced Apple developer who wants this to be a learning project using industry-standard practices.

## Decisions made
- **Game data:** IGDB (Twitch) → **GitHub Action** → per-platform JSON → **GitHub Pages**. Platforms are tiered (`daily`: current-gen; `monthly`: everything else); scheduled runs rebuild only the due tiers. The app downloads a platform's file the first time it's opened, caches it, and checks it for updates (ETag) at its tier's cadence. Upcoming games are included so new releases appear on launch day.
- **User data:** **SwiftData + CloudKit private DB** (free to the developer; each user's own iCloud quota) plus JSON export/import backup. A backend (e.g. Supabase) is deferred until a feature needs it (e.g. public list sharing).
- **Ranking:** drag-and-drop is the core. Head-to-head is an **opt-in** tool. Lists are generic (name, optional cap, optional platform/genre scope). "Top 100" is seeded by default and pinned.
- **Cloudflare Worker live search:** last phase, **fully optional**. Skipping it changes nothing else; missing games use the same manual-add flow as Arcade.

## Architecture

### Repo: one public monorepo (`christian-b-cox/GamesOfOurLives`)
```
GamesOfOurLives/               app target
Packages/GamesCore/            app logic + models (+ tests)
Packages/CatalogFiles/         shared Codable types for the catalog JSON (+ tests)
Tools/catalog-builder/         Swift CLI, depends on CatalogFiles
.github/workflows/             app-ci.yml, catalog-builder-ci.yml, catalog.yml (each paths-filtered)
```
Why one repo: the builder and the app share `CatalogFiles`, so the JSON contract can't drift (a format change is one PR the compiler checks). Repo activity also keeps the scheduled catalog workflow from being auto-disabled (GitHub disables it after 60 days of inactivity). A public repo gets unlimited Actions minutes (including macOS) and free Pages. Generated catalog data goes only to the `gh-pages` branch, never to `main`, and is served at `https://christian-b-cox.github.io/GamesOfOurLives/v1/…`.

### Catalog pipeline (`Tools/catalog-builder`)
- `catalog-builder`: a Swift command-line package (same language as the app; runs on ubuntu in the official `swift` container image, pinned by digest; `swift-actions/setup-swift` lags Swift releases). It encodes output with `CatalogFiles` types.
  - It authenticates via the Twitch client-credentials flow and queries IGDB `release_dates` for one platform in the North America and Worldwide regions (Worldwide is a single date for everywhere, common for digital releases), with fields for title, US date, genres and cover image id. It keeps games someone would rank: `game_type` main game, expansion, standalone expansion, remake, remaster, expanded game or port, with `version_parent = null` to drop editions. That leaves out DLC, bundles, mods, episodes, seasons, forks, packs and updates; cancelled and rumored games are dropped too. It pages 500 at a time and respects the 4 requests/second limit.
  - `platforms.yml` config: curated list of consoles and handhelds (~50–60; PC/mobile excluded at first, since their catalogs are huge), each with `igdbID`, `slug`, `name`, `manufacturer`, `generation`, `refresh: daily|monthly`, and a `regionFilter` (on for consoles, **off for Arcade**).
    - Retro platforms pick up modern homebrew: NES has about 300 games dated after 1995 (2010s–2020s carts) plus 71 undated ones. Add an optional per-platform `lastYear` (e.g. NES 1995) that drops later-dated games, and decide whether it also drops undated ones.
  - Arcade size check: the first build logs the Arcade game count and file size. It's expected to be a few thousand games, about 0.5 MB raw and about 150 KB gzipped. If it comes out huge or noisy, set Arcade to `catalog: none` in `platforms.yml`, and the app falls back to prompts plus freeform add only. The Arcade screen handles both cases.
  - Output: `v1/index.json` (platform metadata, count, content hash, updatedAt, refresh tier) + `v1/platforms/<slug>.json` + `v1/search-index.json` (a slim `{id, title, year, platforms, genres, coverImageID}` list across all platforms for global search; it carries the game-level fields a list entry's snapshot needs, so adding a game from search doesn't need its platform file. Size to be measured in item 6; it was estimated at about 1 MB gzipped before covers and genres were added).
- `.github/workflows/catalog.yml` (`paths:` filtered to `Tools/**` and `Packages/CatalogFiles/**` for push/PR triggers): `schedule` daily (builds the `daily` tier; also the `monthly` tier on the 1st of each month) + `workflow_dispatch` with a `platforms` input (`all` or slugs) for one-off rebuilds. It commits to `gh-pages` only if the hashes changed.
- **Workflow security** (the repo is public):
  - The Twitch client ID/secret live in an `igdb` **deployment environment** restricted to `main`, with no required reviewers so the cron job isn't blocked.
  - Secrets are passed to steps via `env:` and never interpolated into `run:`.
  - Third-party actions are pinned to full commit SHAs, with Dependabot bumping them.
  - Default `permissions: contents: read`.
  - The **build** job has the secrets and read-only access, and uploads an artifact. A separate **publish** job has `contents: write` and no secrets.
  - Never use `pull_request_target`. OIDC isn't applicable, because Twitch doesn't support it.
- Note: IGDB is free for non-commercial use; check Twitch/IGDB terms before monetizing. Attribute IGDB in the app.

### App modules
- Bump to **Swift 6 language mode** (`SWIFT_VERSION = 6.0`, complete strict concurrency) in both the app and `GamesCore`; keep MainActor default isolation.
- `GamesCore` (local SPM package): models, `VersionedSchema` + `SchemaMigrationPlan` from day one (CloudKit schema is additive-only once in production), services, pure logic. **Swift Testing** test target.
- App target: SwiftUI views only, using `@Observable` view models where needed and `@Query` for lists.

### Persistence: one `ModelContainer`, two configurations
1. **Catalog store** (`cloudKitDatabase: .none`, rebuildable cache): `CatalogPlatform` (from index.json, plus etag/downloadedAt) and `CatalogGame { igdbID, title, platformSlug, usReleaseDate?, genres, coverImageID?, isUpcoming }`. The app bundles only `index.json` + `search-index.json`. A `@ModelActor` importer loads each platform on first open and merges updates.
2. **User store** (`cloudKitDatabase: .private(...)`): CloudKit rules apply (no `.unique`; every property defaulted or optional; relationships optional with inverses).
   - `PlayRecord { gameKey, platformSlug, status (notPlayed/played/beaten), updatedAt` + **denormalized snapshot**: `title, year, genres, coverImageID }`. A record existing = the game is reviewed. The snapshot lets the Library and Lists query the user store alone (no cross-store joins) and works for custom games.
   - `CustomGame { id, title, platformSlug (e.g. "arcade"), year?, notes }` → also gets a PlayRecord.
   - `GameList { id, name, cap?, scopePlatforms, scopeGenres, isPinned, usesHeadToHead, entries }`
   - `ListEntry { gameKey, position: Double (fractional indexing, so a move writes one row and CloudKit merges cleanly), addedAt, list` + the same denormalized snapshot `}`. Lists hold *games* (gameKey), not game+platform, so RE4 on GCN and PS4 is one entry. A game doesn't need to be in the Library to go on a list.
   - `PlatformState { slug, isFavorite, favoriteOrder, lastReviewedGameKey?, lastOpenedAt }`. It's created lazily when a platform is first opened or favorited, and drives the Favorites/In Progress sections and Continue.
   - A dedupe pass after sync imports (same gameKey+platform → keep the latest `updatedAt`).
- `gameKey` = `"igdb:<id>"` or `"custom:<uuid>"`.

### Services (in GamesCore)
- Catalog JSON is decoded with the shared `CatalogFiles` types (the same ones the builder encodes with).
- `CatalogService` (actor): fetch `index.json` and `search-index.json` with ETag on launch (throttled) and by pull-to-refresh; download a platform's file on first open; re-check opened platforms at their tier's cadence (daily: on launch, throttled; monthly: when the last check is over a month old), and on pull-to-refresh; hand files to the importer.
- `GameSearch`: global search over `search-index.json` (in memory), used by list "Add games" and by "Find a game".
- `BackupService`: Codable export of the whole user store → `.fileExporter` (Files/iCloud Drive); import with merge. Optional automatic weekly backup file.
- `Ranking`: pure functions for fractional positions (with periodic renormalize) and **binary-insertion head-to-head** (about log₂(n) comparisons; resumable state).

## UI (TabView, 4 tabs)
1. **Platforms** (no onboarding; first launch lands here)
   - Top: a **Continue** card (last platform + next unreviewed game).
   - Sections: **★ Favorites** (user-ordered, as cards with progress rings) → **In Progress** (started, not favorited, most recent first) → **All Platforms** (grouped by manufacturer, sorted by generation). Search filters all sections.
   - Star/unstar via context menu or swipe; reorder favorites in edit mode. An empty Favorites section shows a hint.
   - Platform screen: a searchable list (unreviewed-only by default; sort by title or date) with one-tap Not played / Played / Beaten in each row, plus swipe actions.
   - **Quick Review** card mode: one game at a time with three big buttons and undo, suited to 5-minute sessions.
   - **Arcade** screen: a search field over IGDB arcade games (pick → mark Played/Beaten), memory-jogger prompts (by decade/genre/venue: "mall arcade beat-'em-ups?", "pizza place cabinets?") that pre-fill the search, and a freeform add for anything missing. "Can't find a game?" on any platform opens the same manual-add form.
2. **Library:** every played game. Filters: platforms (multi), status (played/beaten), genre; sort by title/year/platform; search. Swipe/context-menu "Add to list…".
3. **Lists:** pinned Top 100 + user lists; create with name, cap and scope.
   - List detail: ranked `List` with `.onMove`, delete, "Move to #…", a cap indicator, and an "Add games" sheet with two tabs: **My Library** (filtered by the list's scope) and **All Games** (global search), plus custom add. Entries already on the list are marked.
   - **Head-to-head (opt-in):** a per-list toggle "rank new additions head-to-head", plus a "Rank by head-to-head" action. It can be abandoned and resumed.
4. **Settings:** catalog status and refresh, downloaded-platform cache size, iCloud sync status, export/import backup, IGDB attribution.

## Work units (one branch + PR each)
Everything lives in the one repo `christian-b-cox/GamesOfOurLives`; the area tag says where each PR works.
Tick each box in the PR that completes it. Start a fresh Claude session per PR.

- [x] 1. *app* Swift 6 mode, untrack `xcuserdata`, `docs/PLAN.md`, `CLAUDE.md`
- [x] 2. *app* `GamesCore` local package + Swift Testing target wired into the app
- [x] 3. *app* `app-ci.yml`: build + test on PRs, `paths:` filtered to skip `Tools/**`-only changes
- [x] 4. *catalog* `Packages/CatalogFiles`: shared Codable types for index / platform / search-index JSON, with round-trip tests; the app depends on it
- [x] 5. *catalog* `Tools/catalog-builder` CLI: IGDB auth + query for one platform
- [ ] 6. *catalog* `platforms.yml` + all platforms + search index output (log Arcade size)
- [ ] 7. *catalog* tiered workflow + Pages (see Workflow security)
- [ ] 8. *app* `Ranking` pure logic (fractional positions, binary insertion), with tests
- [ ] 9. *app* user-store models V1 + migration plan
- [ ] 10. *app* catalog-store models + two-store container + iCloud capability (real bundle ID needed: currently `devplaceholder…`)
- [ ] 11. *app* dedupe after sync
- [ ] 12. *app* catalog download + importer
- [ ] 13. *app* bundled index + global search
- [ ] 14. *app* TabView shell + Platforms tab (sections, favorites)
- [ ] 15. *app* Continue card + `PlatformState` tracking
- [ ] 16. *app* platform review: list mode
- [ ] 17. *app* Quick Review card mode
- [ ] 18. *app* Arcade search + prompts
- [ ] 19. *app* manual/custom add
- [ ] 20. *app* Library + filters
- [ ] 21. *app* Lists: create/edit/delete + Top 100 seed
- [ ] 22. *app* list detail: drag/move/delete + cap
- [ ] 23. *app* add-games sheet (Library + All Games) + scope
- [ ] 24. *app* head-to-head (opt-in)
- [ ] 25. *app* backup export/import
- [ ] 26. *app* Settings + catalog refresh UI
- [ ] 27. *(optional, skippable)* Cloudflare Worker `GET /search`: holds the IGDB secret, caches the token in KV, trims results and caches them at the edge, rate-limited; App Attest later. Adds a "Search IGDB" button to the manual-add form when it's configured.

## Verification
- **Unit tests (Swift Testing):** fractional positions and renormalize, binary-insertion comparison counts, catalog JSON decoding, backup round-trip (export → wipe → import → equal), dedupe.
- **Catalog:** run the builder locally, then sanity-check counts against known figures (e.g. NES ≈ 700 US releases) and spot-check that a recent PS5 release appears. Trigger the workflow manually with `platforms: all`, then let a scheduled run happen and confirm only the `daily` tier files changed.
- **App:** run in the simulator; review a platform, kill the app, relaunch and Continue; build a list, reorder, apply the cap.
- **Sync:** two simulators/devices on the same Apple ID → change on one, see it on the other; check the CloudKit Console schema before deploying to Production.
- **Refresh:** point the app at Pages, bump a platform file, and confirm pull-to-refresh imports only that platform.
