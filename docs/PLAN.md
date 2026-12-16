# GamesOfOurLives — Plan

## Context
An iPhone app (SwiftUI) for building a "Top 100 games of all time" list, and any other ranked list ("Top Action", "Top PS5"…). Workflow:
1. Browse any console (searchable picker; no required "consoles I owned" setup; ★ favorites pinned to the top) → go through every **US-released** game, most popular first → set its status (*Not Played / Wishlist / Backlog / Played / Paused / Quit / Beaten*).
2. Arcade: IGDB has an Arcade platform (but sparse/unreliable US region data), so Arcade is **search-to-pick** from IGDB's arcade games (no region filter, not meant to be browsed end-to-end) plus memory-jogger prompts and freeform add.
3. A permanent **Library** of everything played, filterable by platform and status.
4. Build **lists** from any game (catalog search, Library, or custom): drag-and-drop ranking, remove, optional size cap, plus an optional "head-to-head" ranking tool.
5. Work in 5-minute sessions; data must never be lost; it syncs via iCloud.
6. Add a game hands-free: "Hey Siri, add a game to Wishlist in GamesOfOurLives".

The repo today is a fresh template (`GamesOfOurLives/MyApp.swift`, `ContentView.swift`) targeting iOS 27.2 with `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, Swift 5.0 language mode. The user is an experienced Apple developer who wants this to be a learning project using industry-standard practices.

## Decisions made
- **Game data:** IGDB (Twitch) → **GitHub Action** → per-platform JSON → **GitHub Pages**. Platforms are tiered (`daily`: current-gen; `monthly`: everything else); scheduled runs rebuild only the due tiers. The app downloads a platform's file the first time it's opened, caches it, and checks it for updates (ETag) at its tier's cadence. Upcoming games are included so new releases appear on launch day.
- **User data:** **SwiftData + CloudKit private DB** (free to the developer; each user's own iCloud quota) plus JSON export/import backup. A backend (e.g. Supabase) is deferred until a feature needs it (e.g. public list sharing).
- **Ranking:** drag-and-drop is the core. Head-to-head is an **opt-in** tool. Lists are generic (name, icon, color, optional cap, optional platform/genre scope). No lists are seeded: the user creates every list, Top 100 included.
- **Statuses vs lists:** a game has exactly **one status**, which says where it is in your life (Not Played, Wishlist, Backlog, Played, Paused, Quit, Beaten) and belongs to the game, not to a platform. **Lists** are your picks and plans, and a game can be in many. Statuses are built in, with default icons and colors; lists get the icon and color you choose.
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
    - The user expects mostly to search for arcade games as they remember them rather than review Arcade end to end. That still needs Arcade's catalog, since search only finds games that are in it, but maybe not a Review flow. Decide in item 6 from the measured size and quality: keep Arcade search-only (item 18 as planned), or, if its most popular games look clean, also let it use the normal Review (no region filter).
  - Output: `v1/index.json` (platform metadata, count, content hash, updatedAt, refresh tier) + `v1/platforms/<slug>.json` + `v1/search-index.json` (a slim `{id, title, year, platforms, genres, coverImageID}` list across all platforms for global search; it carries the game-level fields a list entry's snapshot needs, so adding a game from search doesn't need its platform file. Size to be measured in item 6; it was estimated at about 1 MB gzipped before covers and genres were added).
  - Each `GameEntry` and `SearchEntry` gets an optional `popularity` from IGDB's popularity data (pick the metric in item 6), so the app can order reviews and search results by it. An added optional field doesn't need `v2/`.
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
   - `PlayRecord { gameKey, status, platformSlug?, updatedAt` + **denormalized snapshot**: `title, year, genres, coverImageID }`. **One record per game**, since a status belongs to the game: a game reviewed on one platform is reviewed everywhere. A record existing = the game is reviewed.
     - `status` is stored as a **string** (`notPlayed`, `wishlist`, `backlog`, `played`, `paused`, `quit`, `beaten`) and read through an enum with a fallback, so an older app build that syncs a status added later shows it as an unknown status and leaves it unchanged, instead of failing to decode.
     - `platformSlug`: required for Backlog (the platform you own it on), optional for Wishlist (so Siri never has to ask), and filled in from the platform being reviewed for Played, Paused, Quit and Beaten (editable). That keeps the Library's platform filter working. The snapshot lets the Library and Lists query the user store alone (no cross-store joins) and works for custom games.
   - `CustomGame { id, title, platformSlug (e.g. "arcade"), year?, notes }` → also gets a PlayRecord.
   - `GameList { id, name, iconName, colorName, cap?, scopePlatforms, scopeGenres, sortOrder, usesHeadToHead, entries }`. The icon is an SF Symbol name and the color a name from a fixed palette, both chosen from stock sets. `sortOrder` is the user's order of lists.
   - `ListEntry { gameKey, position: Double (fractional indexing, so a move writes one row and CloudKit merges cleanly), addedAt, list` + the same denormalized snapshot `}`. Lists hold *games* (gameKey), not game+platform, so RE4 on GCN and PS4 is one entry. A game doesn't need to be in the Library to go on a list.
   - `PlatformState { slug, isFavorite, favoriteOrder, lastReviewedGameKey?, lastOpenedAt }`. It's created lazily when a platform is first opened or favorited, and drives the Favorites/In Progress sections and Continue.
   - A dedupe pass after sync imports (same gameKey → keep the latest `updatedAt`).
- `gameKey` = `"igdb:<id>"` or `"custom:<uuid>"`.

### Services (in GamesCore)
- Catalog JSON is decoded with the shared `CatalogFiles` types (the same ones the builder encodes with).
- `CatalogService` (actor): fetch `index.json` and `search-index.json` with ETag on launch (throttled) and by pull-to-refresh; download a platform's file on first open; re-check opened platforms at their tier's cadence (daily: on launch, throttled; monthly: when the last check is over a month old), and on pull-to-refresh; hand files to the importer.
- `GameSearch`: global search over `search-index.json` (in memory), used by list "Add games", "Find a game" and the Siri intent.
- **Siri** (App Intents): "Hey Siri, add a game to Wishlist in GamesOfOurLives" → "Which game?" → "Cuphead" → "Added Cuphead to Wishlist". A spoken phrase can include values the app declares (the statuses) but not free text such as a title, so the title is a follow-up question. It's matched against the bundled search index, so it works offline; with several matches, Siri asks you to pick. Check in that PR whether iOS 27's Siri can take the title in one sentence.
- `BackupService`: Codable export of the whole user store → `.fileExporter` (Files/iCloud Drive); import with merge. Optional automatic weekly backup file.
- `Ranking`: pure functions for fractional positions (with periodic renormalize) and **binary-insertion head-to-head** (about log₂(n) comparisons; resumable state).

## UI (TabView, 4 tabs)
1. **Platforms** (no onboarding; first launch lands here)
   - Top: a **Continue** card (last platform + next unreviewed game).
   - Sections: **★ Favorites** (user-ordered, as cards with progress rings) → **In Progress** (started, not favorited, most recent first) → **All Platforms** (grouped by manufacturer, sorted by generation). Search filters all sections.
   - Star/unstar via context menu or swipe; reorder favorites in edit mode. An empty Favorites section shows a hint.
   - Platform screen: a searchable list (unreviewed only by default; sort by popularity, title or date) with a status button in each row, plus swipe actions.
   - **Review** card mode: one game at a time with undo, suited to 5-minute sessions. It takes any set of games: a platform's, a status's or a list's.
     - The big buttons are the **statuses**: tapping one saves it and moves to the next game. Not Played is how you move past a game you haven't played. With seven statuses, group them (e.g. Not Played / Played / Beaten up front, the rest one tap away).
     - Below them, the user's **lists** as a row of icon-and-color chips. Each is a toggle that doesn't advance; the lit ones are saved along with the status. Adding to a head-to-head list doesn't stop to rank: new additions wait for "Rank by head-to-head".
     - For a platform, it shows only released games (a year- or month-only date counts once that period is over), most popular first, and hides games already reviewed and games without a cover or genres. Those, and upcoming games, stay findable through search. For a status or a list, it goes in that collection's order.
   - Identical titles (e.g. an original and its remake, which IGDB keeps as separate games) are told apart everywhere by the year and platform shown next to the title.
   - **Arcade** screen: a search field over IGDB arcade games (pick → set a status), memory-jogger prompts (by decade/genre/venue: "mall arcade beat-'em-ups?", "pizza place cabinets?") that pre-fill the search, and a freeform add for anything missing. "Can't find a game?" on any platform opens the same manual-add form.
2. **Library:** every game with a Played, Paused, Quit or Beaten status. Filters: platforms (multi), status, genre; sort by title/year/platform; search. Swipe/context-menu "Set status…" and "Add to list…".
3. **Lists:** two sections. **Statuses** (Wishlist, Backlog, Played, Paused, Quit, Beaten) are built-in collections with default icons and colors. **My Lists** holds every list the user creates, in their order; nothing is seeded. Create a list with name, icon, color, cap and scope.
   - Each status or list opens to all its games, with "Set status…" and "Add to list…" on every row and a **Review** button at the top.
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
- [ ] 9. *app* user-store models V1 + migration plan (one `PlayRecord` per game, status stored as a string)
- [ ] 10. *app* catalog-store models + two-store container + iCloud capability (real bundle ID needed: currently `devplaceholder…`)
- [ ] 11. *app* dedupe after sync (by gameKey)
- [ ] 12. *app* catalog download + importer
- [ ] 13. *app* bundled index + global search
- [ ] 14. *app* TabView shell + Platforms tab (sections, favorites)
- [ ] 15. *app* Continue card + `PlatformState` tracking
- [ ] 16. *app* platform review: list mode
- [ ] 17. *app* Review card mode (statuses advance, list chips toggle; any set of games)
- [ ] 18. *app* Arcade search + prompts
- [ ] 19. *app* manual/custom add
- [ ] 20. *app* Library + filters
- [ ] 21. *app* Lists tab: Statuses + My Lists sections; create/edit/delete lists with icon and color
- [ ] 22. *app* list detail: drag/move/delete + cap
- [ ] 23. *app* add-games sheet (Library + All Games) + scope
- [ ] 24. *app* Siri: "add a game to <status>" (App Intents)
- [ ] 25. *app* head-to-head (opt-in)
- [ ] 26. *app* backup export/import
- [ ] 27. *app* Settings + catalog refresh UI
- [ ] 28. *(optional, skippable)* Cloudflare Worker `GET /search`: holds the IGDB secret, caches the token in KV, trims results and caches them at the edge, rate-limited; App Attest later. Adds a "Search IGDB" button to the manual-add form when it's configured.

## Verification
- **Unit tests (Swift Testing):** fractional positions and renormalize, binary-insertion comparison counts, catalog JSON decoding, status string fallback, backup round-trip (export → wipe → import → equal), dedupe.
- **Catalog:** run the builder locally, then sanity-check counts against known figures (e.g. NES: about 820 games dated 1985–1995, plus homebrew until item 6's `lastYear`) and spot-check that a recent PS5 release appears. Trigger the workflow manually with `platforms: all`, then let a scheduled run happen and confirm only the `daily` tier files changed.
- **App:** run in the simulator; review a platform, kill the app, relaunch and Continue; review a status (e.g. Backlog) and a list; build a list, reorder, apply the cap.
- **Sync:** two simulators/devices on the same Apple ID → change on one, see it on the other; check the CloudKit Console schema before deploying to Production.
- **Refresh:** point the app at Pages, bump a platform file, and confirm pull-to-refresh imports only that platform.
