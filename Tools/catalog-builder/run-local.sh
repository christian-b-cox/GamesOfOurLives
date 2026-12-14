#!/bin/sh
# Runs catalog-builder with the Twitch credentials from your login Keychain.
#
# They're exported only to this process and the builder it starts, so they
# never appear in a file, your shell history or a command line. One-time
# setup is in README.md.
#
# Usage: ./run-local.sh platform --igdb-id 18 --slug nes
set -eu

TWITCH_CLIENT_ID=$(security find-generic-password -s catalog-builder.twitch-client-id -w)
TWITCH_CLIENT_SECRET=$(security find-generic-password -s catalog-builder.twitch-client-secret -w)
export TWITCH_CLIENT_ID TWITCH_CLIENT_SECRET

cd "$(dirname "$0")"
exec swift run catalog-builder "$@"
