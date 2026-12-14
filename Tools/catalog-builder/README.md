# catalog-builder

Builds the catalog JSON the app downloads, from [IGDB](https://api-docs.igdb.com/).
It encodes with the shared `CatalogFiles` types. It runs on macOS and on Linux (CI).

```
catalog-builder platform --igdb-id 18 --slug nes   # writes build/catalog/v1/platforms/nes.json
catalog-builder lookups                            # prints IGDB's lookup tables
catalog-builder query games 'fields name; limit 5;'  # runs any query, prints the JSON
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
Tools/catalog-builder/run-local.sh platform --igdb-id 18 --slug nes
```

The first run asks you to allow `security` to read each Keychain item.

## Tests

```sh
swift test --package-path Tools/catalog-builder
```

The tests use canned IGDB responses, so they need no network access or
credentials.
