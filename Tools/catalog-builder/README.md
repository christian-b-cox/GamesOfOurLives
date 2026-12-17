# catalog-builder

Builds the catalog JSON the app downloads, from [IGDB](https://api-docs.igdb.com/).
It encodes with the shared `CatalogFiles` types. It runs on macOS and on Linux (CI).

```
catalog-builder build                      # every platform in platforms.yml -> build/catalog/v1/
catalog-builder build --platforms nes,ps5  # only these (or daily, monthly); the rest keep their files
catalog-builder lookups                    # prints IGDB's lookup tables
catalog-builder query games 'fields name; limit 5;'  # runs any query, prints the JSON
```

## Output

`platforms.yml` lists the platforms; its comments explain each field. `build` writes
`v1/platforms/<slug>.json` for each selected platform, then `v1/index.json` and
`v1/search-index.json` from every platform file in the output directory.

The output directory carries state between runs: a platform not built this run keeps its file,
and a file whose hash hasn't changed keeps its `updatedAt` from the previous `index.json`. A run
that changes nothing writes identical bytes. In CI the published catalog is checked out into it
first.

`./sizes.sh` prints every file's size, raw and gzipped, largest first.

## Publishing

`.github/workflows/catalog.yml` runs the builder, commits the result to the `gh-pages` branch and
deploys it to `https://christian-b-cox.github.io/GamesOfOurLives/v1/`. It builds the daily tier
every day, and everything on the 1st of the month and when the builder changes on `main`. To
rebuild by hand, which also redeploys the site:

```sh
gh workflow run catalog.yml -f platforms=nes,ps5  # or all, daily, monthly
```

## Credentials

The builder reads a Twitch app's credentials from `TWITCH_CLIENT_ID` and
`TWITCH_CLIENT_SECRET`, and from nowhere else. Never put them in a file in
the repo, in code, or on a command line. In CI they come from the `igdb`
environment's secrets.

On a Mac, keep them in your login Keychain. One-time setup: each command
prompts for the value, so it stays out of your shell history:

```sh
security add-generic-password -a "$USER" -s catalog-builder.twitch-client-id -w
security add-generic-password -a "$USER" -s catalog-builder.twitch-client-secret -w
```

Then run the builder through `run-local.sh`. It exports the two variables
to the builder's process only:

```sh
Tools/catalog-builder/run-local.sh build --platforms nes
```

The first run asks you to allow `security` to read each Keychain item.

## Tests

```sh
swift test --package-path Tools/catalog-builder
```

The tests use canned IGDB responses, so they need no network access or
credentials.

## Useful queries

`query` posts any [Apicalypse](https://api-docs.igdb.com/#apicalypse-1) query. Run them
through `run-local.sh`; save long output to a file.

```sh
R=Tools/catalog-builder/run-local.sh

# A platform's IGDB id (for --igdb-id)
$R query platforms 'fields name, abbreviation; where name ~ *"PlayStation 5"*;'

# How IGDB classifies a game: type, parent, edition-of, platforms
$R query games 'fields name, game_type.type, parent_game.name, version_parent.name, platforms.abbreviation; where name = "Elden Ring: Shadow of the Erdtree";'

# A game's raw release dates on a platform (date is midnight UTC; IGDB never returns d)
$R query release_dates 'fields date, date_format, y, m, human, release_region; where game = 358 & platform = 18;'

# Several queries in one request (up to 10), each result under its name
$R query multiquery '
query games "Expansions" { fields name, parent_game.name; where game_type = 2; sort total_rating_count desc; limit 30; };
query release_dates/count "PS5 NA rows" { where platform = 167 & release_region = 2; };
' > ~/Desktop/igdb-output.json
```
