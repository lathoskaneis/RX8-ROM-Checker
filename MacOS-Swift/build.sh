#!/bin/bash
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
DEST="$ROOT/Apps/macOS Swift/RX-8 ROM Checker.app"
if [ -e "$DEST" ]; then
    echo "Refusing to overwrite: $DEST" >&2
    exit 1
fi
TEMP="$(mktemp "${TMPDIR:-/tmp}/romchecker.XXXXXXXX")"
trap 'rm -f "$TEMP"' EXIT
swiftc -O -framework AppKit -framework CryptoKit "$HERE/RomInspector.swift" "$HERE/Main.swift" \
    -o "$TEMP"
mkdir -p "$ROOT/Apps/macOS Swift"
mkdir "$DEST"
mkdir -p "$DEST/Contents/MacOS" "$DEST/Contents/Resources"
cp "$TEMP" "$DEST/Contents/MacOS/RomChecker"
cp "$HERE/Info.plist" "$DEST/Contents/Info.plist"
cp "$HERE/RomChecker.icns" "$DEST/Contents/Resources/RomChecker.icns"
echo "Created: $DEST"
