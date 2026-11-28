#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/cloudflare-dist"

if [[ ! -f "$ROOT/web/build/link/gta4.wasm" || ! -f "$ROOT/web/build/link/index.html" ]]; then
  echo "The built web runtime is missing from web/build/link." >&2
  exit 1
fi
if [[ ! -f "$ROOT/LibertyRecompLib/aes_key.bin" ]]; then
  echo "The AES key file is missing from LibertyRecompLib/aes_key.bin." >&2
  exit 1
fi

rm -rf "$DIST"
mkdir -p "$DIST/app0/hub" "$DIST/app0/fonts" "$DIST/iso"
cp -R "$ROOT/web/build/link/." "$DIST/"
cp -R "$ROOT/ps5/package/hub/." "$DIST/app0/hub/"
cp -R "$ROOT/ps5/assets/fonts/." "$DIST/app0/fonts/"
cp "$ROOT/LibertyRecompLib/aes_key.bin" "$DIST/iso/aes_key"

echo
echo "Cloudflare Pages files are ready in:"
echo "  $DIST"
echo
echo "Upload the CONTENTS of cloudflare-dist to a Cloudflare Pages project."
echo "Do not put your ISO or Title Update in this folder."
