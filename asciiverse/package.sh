#!/bin/sh
# Packs the build for av: one archive per catalog title and target,
# dist/<id>-<target>.tar.gz (.zip for Windows), as hub/catalog/SCHEMA.md
# asks: cacafire-... and cacademo-..., each with its program at the top
# beside the README, the licences and PATCHES.md.
#
#   asciiverse/package.sh x86_64-unknown-linux-musl
set -eu
cd "$(dirname "$0")/.."
target="$1"
case "$target" in *windows*) exe=.exe ;; *) exe= ;; esac
mkdir -p dist
for id in cacafire cacademo; do
  stage=stage/$id
  rm -rf "$stage" && mkdir -p "$stage"
  cp "out/$id$exe" README COPYING COPYING.LGPL AUTHORS PATCHES.md "$stage/"
  if [ -n "$exe" ]; then
    (cd "$stage" && zip -qr "../../dist/$id-$target.zip" .)
  else
    tar -czf "dist/$id-$target.tar.gz" -C "$stage" .
  fi
done
ls dist
