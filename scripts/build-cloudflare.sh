#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DIST="$ROOT/cloudflare-dist"
WASM_CHUNK_BYTES=$((20 * 1024 * 1024))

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

# Pages limits a single static asset to 25 MiB. Keep each wasm part at 20 MiB.
split -b "$WASM_CHUNK_BYTES" -d -a 3 "$DIST/gta4.wasm" "$DIST/gta4.wasm.part"
PARTS="$(find "$DIST" -maxdepth 1 -type f -name 'gta4.wasm.part???' | wc -l | tr -d ' ')"
if [[ "$PARTS" -lt 1 || "$PARTS" -gt 16 ]]; then
  echo "Unexpected WebAssembly part count: $PARTS" >&2
  exit 1
fi
printf '{"parts": %s}\n' "$PARTS" > "$DIST/gta4.wasm.parts.json"
rm "$DIST/gta4.wasm"

echo
echo "Cloudflare Pages files are ready in:"
echo "  $DIST"
echo
echo "WebAssembly split into $PARTS parts, each smaller than 25 MiB."
echo "Connect this repository to Cloudflare Pages with Git integration."
echo "Build command: bash scripts/build-cloudflare.sh"
echo "Build output directory: cloudflare-dist"
echo "Do not upload any game ISO or Title Update."
