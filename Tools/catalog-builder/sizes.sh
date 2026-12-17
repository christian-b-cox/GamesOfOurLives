#!/bin/sh
# Prints each catalog file's size, raw and gzipped (roughly what GitHub Pages sends), largest
# first. Usage: ./sizes.sh [catalog directory, default build/catalog]
set -eu

cd "$(dirname "$0")"
dir=${1:-build/catalog}
printf '%10s %10s  %s\n' raw gzipped file
find "$dir/v1" -name '*.json' | while read -r file; do
  raw=$(($(wc -c < "$file")))
  gzipped=$(($(gzip -9c "$file" | wc -c)))
  printf '%10d %10d  %s\n' "$raw" "$gzipped" "${file#"$dir"/}"
done | sort -rn
