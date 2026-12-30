#!/bin/sh
# Copies the published index.json and search-index.json into the app, each with its ETag, so a first
# launch works offline. Runs as a build phase, because catalog data is never committed to main.
#
# A download is reused for a day, so most builds make no request. If a download fails, an older copy
# is used. With no copy at all, a Debug build goes on without the files (the app then downloads them
# when it launches), but a Release build fails rather than ship without them.
set -eu

base_url=https://christian-b-cox.github.io/GamesOfOurLives/v1
resources="$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH"
# The script sandbox blocks DERIVED_FILE_DIR, but allows the rest of the target's temp folder.
downloads="$TARGET_TEMP_DIR/catalog"
mkdir -p "$downloads" "$resources"

for name in index search-index; do
  cached="$downloads/$name"
  if [ -z "$(find "$cached.json" -mmin -1440 2>/dev/null)" ]; then
    # --compressed matches what URLSession asks for, so the ETag is the one the app would get.
    # curl's error goes in the warning, because xcodebuild -quiet (used in CI) hides other output.
    if error=$(curl --fail --silent --show-error --compressed --max-time 60 --retry 2 \
      --etag-save "$cached.new.etag" --output "$cached.new.json" "$base_url/$name.json" 2>&1 \
      || { code=$?; echo "curl exit code $code"; exit $code; }); then
      # The JSON last: until it's replaced it still looks old, so a build stopped here tries again.
      mv "$cached.new.etag" "$cached.etag"
      mv "$cached.new.json" "$cached.json"
    elif [ -f "$cached.json" ]; then
      echo "warning: Couldn't download $name.json ($error), so the app gets an older copy."
    elif [ "$CONFIGURATION" = Release ]; then
      echo "error: Couldn't download $name.json ($error), and there's no older copy to bundle."
      exit 1
    else
      echo "warning: Couldn't download $name.json ($error), so the app is built without it."
      continue
    fi
  fi
  cp "$cached.json" "$cached.etag" "$resources/"
done
