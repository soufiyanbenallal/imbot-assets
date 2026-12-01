#!/usr/bin/env bash
# Builds the espeak-ng bundle the desktop app downloads for the Darija voice (Settings → Local models → Darija voice → Install).
#
#   scripts/build-espeak-ng.sh [out-dir]
#
# Output: espeak-ng-1.52.0-macos-universal.tar.gz containing
#   espeak-ng/espeak-ng          one static universal binary (arm64 + x86_64), no audio output, no Homebrew paths
#   espeak-ng/espeak-ng-data/    the compiled voices and dictionaries
#   espeak-ng/COPYING, SOURCE.txt  GPL-3.0 licence and where the exact source is
# and prints the sha256 to pin in packages/runtime-core/src/voice/nodeHost.ts (ESPEAK_BUNDLES).
#
# espeak-ng is GPL-3.0. The app runs it as a separate program and never links it, and the bundle carries the licence and
# the source location, which is what the GPL asks of a binary distribution.
set -euo pipefail

VERSION=1.52.0
SOURCE_SHA256=${SOURCE_SHA256:-}
OUT=${1:-"$(pwd)/espeak-ng-dist"}
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$OUT"

if [ -n "${SOURCE_TARBALL:-}" ]; then
  cp "$SOURCE_TARBALL" "$WORK/src.tar.gz"
else
  echo "Fetching espeak-ng $VERSION source"
  curl -fsSL -o "$WORK/src.tar.gz" "https://github.com/espeak-ng/espeak-ng/archive/refs/tags/$VERSION.tar.gz"
fi
ACTUAL=$(shasum -a 256 "$WORK/src.tar.gz" | cut -d' ' -f1)
if [ -n "$SOURCE_SHA256" ] && [ "$ACTUAL" != "$SOURCE_SHA256" ]; then echo "Source checksum mismatch: $ACTUAL" >&2; exit 1; fi
tar -xzf "$WORK/src.tar.gz" -C "$WORK"
SRC=$(find "$WORK" -mindepth 1 -maxdepth 1 -type d | head -1)

echo "Building (universal, static, no audio)"
cmake -S "$SRC" -B "$WORK/build" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=11.0 \
  -DBUILD_SHARED_LIBS=OFF \
  -DUSE_LIBPCAUDIO=OFF -DUSE_LIBSONIC=OFF -DUSE_ASYNC=OFF -DUSE_MBROLA=OFF -DUSE_KLATT=ON -DUSE_SPEECHPLAYER=OFF \
  -DESPEAK_COMPAT=OFF >/dev/null
cmake --build "$WORK/build" --config Release -j "$(sysctl -n hw.ncpu)" >/dev/null

BUNDLE="$WORK/bundle/espeak-ng"
mkdir -p "$BUNDLE"
cp "$WORK/build/src/espeak-ng" "$BUNDLE/espeak-ng"
cp -R "$WORK/build/espeak-ng-data" "$BUNDLE/espeak-ng-data"
cp "$SRC/COPYING" "$BUNDLE/COPYING"
cat > "$BUNDLE/SOURCE.txt" <<EOF
espeak-ng $VERSION, GPL-3.0-or-later (see COPYING).
Built unmodified from https://github.com/espeak-ng/espeak-ng/archive/refs/tags/$VERSION.tar.gz
Source archive sha256: $ACTUAL
Build script: scripts/build-espeak-ng.sh in the Imbot repository.
EOF
codesign --force --sign - "$BUNDLE/espeak-ng" 2>/dev/null || true

echo "Checking the binary runs on its own data"
"$BUNDLE/espeak-ng" --path="$BUNDLE" -q --ipa -v ar "السلام عليكم" | grep -q . || { echo "espeak-ng produced no phonemes" >&2; exit 1; }
lipo -archs "$BUNDLE/espeak-ng"
if otool -L "$BUNDLE/espeak-ng" | grep -q homebrew; then echo "The binary still points into Homebrew" >&2; exit 1; fi

NAME="espeak-ng-$VERSION-macos-universal.tar.gz"
tar -czf "$OUT/$NAME" -C "$WORK/bundle" espeak-ng
echo "$OUT/$NAME"
shasum -a 256 "$OUT/$NAME"
