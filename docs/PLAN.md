# GamesOfOurLives — Plan

## Context
An iPhone app (SwiftUI) for building a "Top 100 games of all time" list, and any other ranked list ("Top Action", "Top PS5"…). Workflow:
1. Browse any console (searchable picker; no required "consoles I owned" setup; ★ favorites pinned to the top) → go through every **US-released** game, most popular first → set its status (*Not Played / Wishlist / Backlog / Playing / Played / Paused / Quit / Beaten*).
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
- **Statuses vs lists:** a game has exactly **one status**, which says where it is in your life (Not Played, Wishlist, Backlog, Playing, Played, Paused, Quit, Beaten) and belongs to the game, not to a platform. **Lists** are your picks and plans, and a game can be in many. Statuses are built in, with default icons and colors; lists get the icon and color you choose.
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
  - `platforms.yml` (in `Tools/catalog-builder`, parsed with Yams): 31 consoles and handhelds plus Arcade, each with `igdbID`, `slug` (permanent: user records store it), `name`, `manufacturer`, `generation`, `refresh: daily|monthly`, an optional `regionFilter` (default on; **off for Arcade**) and an optional `lastYear`. Adding a platform later is one line and reaches the app with no app update. PC and mobile are left out, since their catalogs are huge (see item 29).
    - `lastYear` drops games first released after that year, i.e. modern homebrew on retro platforms (NES had about 300). It's set for NES, SNES, Genesis, GBA, DS, PS1 and Dreamcast. PSP has none: it kept getting real digital releases after 2014 (Trails in the Sky SC, PSone Classics). IGDB misdates a few games past a cutoff (Soul Reaver on Dreamcast, a Yu-Gi-Oh! on GBA); they stay addable by hand. Undated games are kept, because on NES they include real releases such as Clash at Demonhead; so on a platform with `lastYear`, the app treats an undated game as released.
  - Arcade (measured in item 6: 4,383 games, 578 KB raw, 107 KB gzipped) is built like any platform but with no region filter, so its games are in global search. It's **search-only**: the app gives it its own screen (item 18) and no Review. Its top games by popularity are mostly cabinet versions of console games (e.g. PlayChoice-10), which share the console game's score.
  - Output: `v1/index.json` (platform metadata, count, content hash, updatedAt, refresh tier) + `v1/platforms/<slug>.json` + `v1/search-index.json` (a slim `{id, title, year, platforms, genres, coverImageID}` list across all platforms for global search; it carries the game-level fields a list entry's snapshot needs, so adding a game from search doesn't need its platform file. Measured in item 6: 50,023 games, 8.0 MB raw, 1.31 MB gzipped; measured in item 13 on an iPhone 16, release build: decoding takes 0.12 s, the first search 0.24 s in all and later ones under 10 ms, so no games are dropped).
  - Each `GameEntry` and `SearchEntry` has an optional `popularity`, from IGDB's **Played** popularity type: the share of IGDB users (people tracking games on igdb.com) who marked the game as played. It's an all-time ranking; Visits tracks this week's trends, and `total_rating_count` covers only about a quarter of NES games. IGDB recalculates it daily, so it's stored as a coarse score (10 points per factor of 10) that rarely changes, which keeps files byte-stable. Each run fetches all Played rows once, about 200 requests. The build log counts each platform's changed scores, to check that retro platforms barely churn. Popularity only sets the order. It never decides which games are listed.
- `.github/workflows/catalog.yml`: `schedule` daily (builds the `daily` tier; every tier on the 1st of each month) + `workflow_dispatch` with a `platforms` input (`all`, a tier or slugs) for one-off rebuilds + pushes to `main` that change the builder, `platforms.yml` or `Packages/CatalogFiles` (builds everything). PRs don't run it: they can't use the `igdb` environment, and `catalog-builder-ci.yml` tests them. The build job checks `gh-pages` out into the builder's output directory first, then runs `catalog-builder build --platforms …`. Platforms not rebuilt keep their files, a file whose hash is unchanged keeps its `updatedAt`, and a run that changes nothing writes identical bytes, so "commit if anything changed" is just `git diff`. The workflow then deploys the branch's files with the Pages action, because GitHub doesn't start a Pages build for commits pushed with `GITHUB_TOKEN`.
- **Workflow security** (the repo is public):
  - The Twitch client ID/secret live in an `igdb` **deployment environment** restricted to `main`, with no required reviewers so the cron job isn't blocked.
  - Secrets are passed to steps via `env:` and never interpolated into `run:`.
  - Third-party actions are pinned to full commit SHAs, with Dependabot bumping them.
  - Default `permissions: contents: read`.
  - The **build** job has the secrets and read-only access, and uploads an artifact. A separate **publish** job has `contents: write` and no secrets, and a **deploy** job has only `pages: write` and `id-token: write`.
  - Never use `pull_request_target`. OIDC can't replace the IGDB secrets, because Twitch doesn't support it; only the Pages deploy uses it.
- Note: IGDB is free for non-commercial use; check Twitch/IGDB terms before monetizing. Attribute IGDB in the app.

### App modules
- Bump to **Swift 6 language mode** (`SWIFT_VERSION = 6.0`, complete strict concurrency) in both the app and `GamesCore`; keep MainActor default isolation.
- `GamesCore` (local SPM package): models, `VersionedSchema` + `SchemaMigrationPlan` from day one (CloudKit schema is additive-only once in production), services, pure logic. **Swift Testing** test target.
- App target: SwiftUI views only, using `@Observable` view models where needed and `@Query` for lists.

### Persistence: two `ModelContainer`s
Each store has its own container: see `CatalogStore` for why. `@Query` reads the user store, the one in the environment. Catalog data is read with iOS 27's `ResultsObserver` on the catalog container, which also updates live and can change its filter and sort (item 16's search and sort menu) and can live outside a view (item 17's review session). Measured in item 14 with 20,000 games: created in 59 ms, the first 50 rows in 4 ms, a filter change in 14 ms; reading every row took 575 ms, so a list should touch only what it shows. A predicate SwiftData can't run (an array's `contains`, a computed property) crashes rather than throws, with `@Query` and plain fetches too, so test each one.
1. **Catalog store** (`cloudKitDatabase: .none`, rebuildable cache): `CatalogPlatform` (from index.json, plus importedHash/importedAt), `CatalogIndexState` (the index's ETag and when it was last checked) and `CatalogGame { igdbID, title, platformSlug, usReleaseDate?, genres, coverImageID?, isUpcoming }`. The app bundles only `index.json` + `search-index.json`, each with its ETag. A build phase (`Scripts/bundle-catalog.sh`) downloads them at most once a day, so they're never in the source tree; a Release build fails if it has no copy. `CatalogImporter` loads each platform on first open and merges updates, each in one save; games no longer in a file are deleted, since user records have their own snapshot. It's a plain actor, because a `@ModelActor` ran on the main thread. `CatalogGame` has no `#Unique`, which made saving Switch's 20,000 games take 14 seconds instead of 1; the importer keeps rows unique.
2. **User store** (`cloudKitDatabase: .private(...)`): CloudKit rules apply (no `.unique`; every property defaulted or optional; relationships optional with inverses).
   - `PlayRecord { id, gameKey, status, platformSlug?, updatedAt` + **denormalized snapshot**: `title, year, genres, coverImageID }`. **One record per game**, since a status belongs to the game: a game reviewed on one platform is reviewed everywhere. A record existing = the game is reviewed.
     - `status` is stored as a **string** (`notPlayed`, `wishlist`, `backlog`, `playing`, `played`, `paused`, `quit`, `beaten`) and read through an enum with a fallback, so an older app build that syncs a status added later shows it as an unknown status and leaves it unchanged, instead of failing to decode.
     - `platformSlug`: required for Backlog (the platform you own it on), optional for Wishlist (so Siri never has to ask), and filled in from the platform being reviewed for Playing, Played, Paused, Quit and Beaten (editable). That keeps the Library's platform filter working. The snapshot lets the Library and Lists query the user store alone (no cross-store joins) and works for custom games.
   - `CustomGame { id, title, platformSlug (e.g. "arcade"), year?, notes }` → also gets a PlayRecord.
   - `GameList { id, name, iconName, colorName, cap?, scopePlatforms, scopeGenres, sortOrder, usesHeadToHead, entries }`. The icon is an SF Symbol name and the color a name from a fixed palette, both chosen from stock sets. `sortOrder` is the user's order of lists.
   - `ListEntry { id, gameKey, position: Double (fractional indexing, so a move writes one row and CloudKit merges cleanly), addedAt, list` + the same denormalized snapshot `}`. Lists hold *games* (gameKey), not game+platform, so RE4 on GCN and PS4 is one entry. A game doesn't need to be in the Library to go on a list. Entries sort by `Ranking.SortKey` (position, then `gameKey`), so two that were put in the same place on different devices have the same order everywhere. In a `SortDescriptor`, give `gameKey` the `.lexical` comparator; the default is localized, so it could differ between devices.
   - `PlatformState { id, slug, isFavorite, favoriteOrder, lastReviewedGameKey?, lastOpenedAt? }`. It's created lazily when a platform is first opened or favorited, and drives the Favorites/In Progress sections and Continue.
   - **Duplicates** (item 30, deferred): two devices, or a reinstalled app whose iCloud download hasn't finished, can each create a record for the same thing. CloudKit can't prevent that, and the copies never go away by themselves, but nothing is lost, and a dedupe added later cleans up old ones too. Its design:
     - Copies are `PlayRecord`s with the same `gameKey`, `ListEntry`s with the same list and `gameKey` (skip entries with no list: the list may not have arrived yet), and `PlatformState`s with the same `slug`.
     - Keep the copy with the **lowest `id`**, copy the latest values into it, then delete the others, all in one save. Don't keep "the latest" copy itself: if one is edited while another device dedupes, each device could delete the one the other kept. The lowest `id` is never deleted anywhere.
     - Latest values: `PlayRecord` by `updatedAt`, `ListEntry` by `addedAt`, `PlatformState` by `lastOpenedAt` (but a favorite on any copy stays one, with the `favoriteOrder` of the favorited copy with the lowest `id`). On a tie, the lowest `id`'s.
     - Run it each time a CloudKit import ends (`NSPersistentCloudKitContainer.eventChangedNotification`). That isn't documented for SwiftData, so check it on a device; the fallback is SwiftData's `HistoryObserver`, which also fires for the app's own saves.
     - Copies still exist between a sync and the merge. `FavoritePlatforms` assumes one state per platform, so make it count each platform once and write changes to every copy; otherwise unfavoriting one copy is undone by the merge.
- `gameKey` = `"igdb:<id>"` or `"custom:<uuid>"`.

### Services (in GamesCore)
- Catalog JSON is decoded with the shared `CatalogFiles` types (the same ones the builder encodes with).
- `CatalogService` (actor): fetch `index.json` and `search-index.json` with ETag on launch (at most hourly) and by pull-to-refresh; when a platform is opened or pulled to refresh, download its file if it has changed; hand files to the importer. Comparing hashes needs no request, so the app doesn't use the refresh tiers. Pages' ETags come from a file's modified time and size, so a deploy can change them for files whose bytes didn't change: download a platform only when its `contentHash` in `index.json` differs from the hash of the file last imported.
- `GameSearch`: global search over `search-index.json` (read on the first search, then kept in memory). The downloaded copy and its ETag are files in Caches; without them it uses the bundled copy. Each word typed must begin a word of the title; exact titles rank first, then popularity, with a head start for titles that begin with the query. Numbers match Roman numerals (2 to 20), but misspellings and abbreviations ("re4") don't match. Used by list "Add games", "Find a game" and the Siri intent.
- **Siri** (App Intents): "Hey Siri, add a game to Wishlist in GamesOfOurLives" → "Which game?" → "Cuphead" → "Added Cuphead to Wishlist". A spoken phrase can include values the app declares (the statuses) but not free text such as a title, so the title is a follow-up question. It's matched against the bundled search index, so it works offline; with several matches, Siri asks you to pick. Check in that PR whether iOS 27's Siri can take the title in one sentence.
- `BackupService`: Codable export of the whole user store → `.fileExporter` (Files/iCloud Drive); import with merge. Optional automatic weekly backup file.
- `Ranking`: pure functions for fractional positions (renormalized only when a gap has no `Double` left in it) and **binary-insertion head-to-head** (about log₂(n) comparisons; resumable state).

## UI (TabView, 4 tabs: Library, Lists, Platforms, Search)
No onboarding: the app opens on Library, whose empty state has buttons for Platforms and Search. Settings is a gear at the top right of Library, Lists and Platforms.

Colors: purple for anything tapped or selected (the accent), hunter green for favorites, and royal blue for progress and completion. Each has a dark-mode variant that's readable on black.

1. **Platforms**
   - Top: a **Continue** card (last platform + next unreviewed game).
   - Sections: **★ Favorites** (user-ordered, as cards with progress rings) → **In Progress** (started, not favorited, most recent first) → **All Platforms** (grouped by manufacturer, the one with the most platforms first; oldest generation first). The Search tab finds platforms.
   - Star/unstar via context menu or swipe; reorder favorites in edit mode, where the cards become rows (iOS 27's grid reordering doesn't work inside a `List`). An empty Favorites section shows a hint.
   - Platform screen: a searchable list (unreviewed only by default; sort by popularity, title or date) with a status button in each row, plus swipe actions.
   - **Review** card mode: one game at a time with undo, suited to 5-minute sessions. It takes any set of games: a platform's, a status's or a list's.
     - The big buttons are the **statuses**: tapping one saves it and moves to the next game. Not Played is how you move past a game you haven't played. With eight statuses, group them (e.g. Not Played / Played / Beaten up front, the rest one tap away).
     - Below them, the user's **lists** as a row of icon-and-color chips. Each is a toggle that doesn't advance; the lit ones are saved along with the status. Adding to a head-to-head list doesn't stop to rank: new additions wait for "Rank by head-to-head".
     - For a platform, it shows only released games (a year- or month-only date counts once that period is over), most popular first, and hides games already reviewed and games without a cover or genres. Those, and upcoming games, stay findable through search. For a status or a list, it goes in that collection's order.
     - Multi-up review: 1-up (full details), 4-up and 8-up (cover, title, year). Tapping a tile sets its status; swiping the page marks the untouched tiles Not Played and goes to the next page; the opposite swipe undoes the whole page. Avoid the screen-edge back swipe. All three views share one queue.
     - A cleared platform can later show new games: new releases, or IGDB adding a missing date, cover or genres. Show them as "N new" so it doesn't look like a bug.
     - Screenshots in 1-up: IGDB has `screenshots` (by `image_id`), but the app can't ask IGDB directly, so the ids would go in platform files as an optional `screenshotImageIDs` (not in the search index). That's about +0.7 MB raw on PS5; decide in item 17.
   - Identical titles (e.g. an original and its remake, which IGDB keeps as separate games) are told apart everywhere by the year and platform shown next to the title.
   - **Arcade** screen: a search field over IGDB arcade games (pick → set a status), memory-jogger prompts (by decade/genre/venue: "mall arcade beat-'em-ups?", "pizza place cabinets?") that pre-fill the search, and a freeform add for anything missing. "Can't find a game?" on any platform opens the same manual-add form.
2. **Library:** every game with a Playing, Played, Paused, Quit or Beaten status. Filters: platforms (multi), status, genre; sort by title/year/platform; search. Swipe/context-menu "Set status…" and "Add to list…".
3. **Lists:** two sections. **Statuses** (Wishlist, Backlog, Playing, Played, Paused, Quit, Beaten) are built-in collections with default icons and colors. **My Lists** holds every list the user creates, in their order; nothing is seeded. Create a list with name, icon, color, cap and scope.
   - Each status or list opens to all its games, with "Set status…" and "Add to list…" on every row and a **Review** button at the top.
   - List detail: ranked `List` with `.onMove`, delete, "Move to #…", a cap indicator, and an "Add games" sheet with two tabs: **My Library** (filtered by the list's scope) and **All Games** (global search), plus custom add. Entries already on the list are marked.
   - **Head-to-head (opt-in):** a per-list toggle "rank new additions head-to-head", plus a "Rank by head-to-head" action. It can be abandoned and resumed.
4. **Search:** one field for platforms (item 14), games (item 16, when a result has something to open) and the user's lists (item 21).
5. **Settings** (a sheet, not a tab): catalog status and refresh, downloaded-platform cache size, iCloud sync status, export/import backup, IGDB attribution.

## Work units (one branch + PR each)
Everything lives in the one repo `christian-b-cox/GamesOfOurLives`; the area tag says where each PR works.
Tick each box in the PR that completes it. Start a fresh Claude session per PR.

- [x] 1. *app* Swift 6 mode, untrack `xcuserdata`, `docs/PLAN.md`, `CLAUDE.md`
- [x] 2. *app* `GamesCore` local package + Swift Testing target wired into the app
- [x] 3. *app* `app-ci.yml`: build + test on PRs, `paths:` filtered to skip `Tools/**`-only changes
- [x] 4. *catalog* `Packages/CatalogFiles`: shared Codable types for index / platform / search-index JSON, with round-trip tests; the app depends on it
- [x] 5. *catalog* `Tools/catalog-builder` CLI: IGDB auth + query for one platform
- [x] 6. *catalog* `platforms.yml` + all platforms + index and search index + popularity
- [x] 7. *catalog* tiered workflow + Pages (see Workflow security)
- [x] 8. *app* `Ranking` pure logic (fractional positions, binary insertion), with tests
- [x] 9. *app* user-store models V1 + migration plan (one `PlayRecord` per game, status stored as a string)
- [x] 10. *app* catalog-store models + two-store container + iCloud capability (with Background Modes → Remote notifications, which CloudKit requires)
- [x] 11. *app* stable `id`s on `PlayRecord`, `ListEntry` and `PlatformState`, for a later dedupe (item 30)
- [x] 12. *app* catalog download + importer
- [x] 13. *app* bundled index + global search
- [x] 14. *app* TabView shell + Platforms tab (sections, favorites) + platform search
- [x] 14a. *app* UI test of reordering favorites: tried and dropped. It nearly always passed locally, but on GitHub's overloaded Macs the drag snapped back or the app didn't launch in time. Check it by hand instead (see Verification)
- [ ] 15. *app* Continue card + `PlatformState` tracking + In Progress section
- [ ] 16. *app* platform review: list mode + progress rings + games in the Search tab
- [ ] 17. *app* Review card mode (statuses advance, list chips toggle; 1-up, 4-up and 8-up; any set of games)
- [ ] 18. *app* Arcade search + prompts
- [ ] 18a. *app* snapshot tests of game rows, review cards and favorite cards, each in dark, light and an accessibility text size. It waits until here so the main screens have settled. Likely uses Point-Free's `swift-snapshot-testing`; record on one fixed simulator and iOS version, the same as CI's
- [ ] 19. *app* manual/custom add, including "Other platform" with a typed name for consoles not in the catalog
- [ ] 20. *app* Library + filters
- [ ] 21. *app* Lists tab: Statuses + My Lists sections; create/edit/delete lists with icon and color; lists in the Search tab
- [ ] 22. *app* list detail: drag/move/delete + cap
- [ ] 23. *app* add-games sheet (Library + All Games) + scope
- [ ] 24. *app* Siri: "add a game to <status>" (App Intents)
- [ ] 25. *app* head-to-head (opt-in)
- [ ] 26. *app* backup export/import
- [ ] 27. *app* Settings + catalog refresh UI
- [ ] 28. *(optional, skippable)* Cloudflare Worker `GET /search`: holds the IGDB secret, caches the token in KV, trims results and caches them at the edge, rate-limited; App Attest later. Adds a "Search IGDB" button to the manual-add form when it's configured.
- [ ] 29. *(optional, needs 28)* PC (Windows) through live search. PC is ~190k US release rows, too big for the catalog; it's searched via item 28's Worker, and its games added like custom ones.
- [ ] 30. *app* **(required before any TestFlight or App Store release, or using a second device)** dedupe after sync (see Duplicates under Persistence), with a real two-device sync check

## Verification
- **Unit tests (Swift Testing):** fractional positions and renormalize, binary-insertion comparison counts, catalog JSON decoding, status string fallback, backup round-trip (export → wipe → import → equal), dedupe (item 30).
- **Catalog:** run the builder locally, then sanity-check counts against known figures (e.g. NES: 895 games with `lastYear` 1995 (71 undated)) and spot-check that a recent PS5 release appears. Trigger the workflow manually with `platforms: all`, then let a scheduled run happen and confirm only the `daily` tier files changed.
- **Favorites** (by hand before a release, on a device): star three platforms, drag the last to the top, relaunch, and check the order was kept. If a row snaps back when dropped, that's a bug to chase.
- **App:** run in the simulator; review a platform, kill the app, relaunch and Continue; review a status (e.g. Backlog) and a list; build a list, reorder, apply the cap.
- **Sync:** two simulators/devices on the same Apple ID → change on one, see it on the other; check the CloudKit Console schema before deploying to Production.
- **Refresh:** point the app at Pages, bump a platform file, and confirm pull-to-refresh imports only that platform.
