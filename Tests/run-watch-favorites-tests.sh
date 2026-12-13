#!/bin/zsh
set -eu
test_root="$(cd "$(dirname "$0")/.." && pwd)"
test_output_dir="$(mktemp -d "${TMPDIR:-/tmp}/watch-favorites-tests.XXXXXX")"
trap 'rm -rf "$test_output_dir"' EXIT
xcrun swiftc "$test_root/WatchApp/WatchFavorites.swift" \
  "$test_root/Tests/WatchFavoritesTests.swift" -o "$test_output_dir/WatchFavoritesTests"
"$test_output_dir/WatchFavoritesTests"
