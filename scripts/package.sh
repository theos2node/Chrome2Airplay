#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VERSION="$(python3 - "$ROOT/extension/manifest.json" <<'PY'
import json
import sys
print(json.load(open(sys.argv[1]))["version"])
PY
)"
NAME="chrome2airplay-${VERSION}"
DIST="$ROOT/dist"
STAGING="$DIST/$NAME"

rm -rf "$STAGING" "$DIST/$NAME.zip"
mkdir -p "$STAGING"

cp -R "$ROOT/extension" "$STAGING/extension"
cp -R "$ROOT/NativeHost" "$STAGING/NativeHost"
cp -R "$ROOT/scripts" "$STAGING/scripts"
cp -R "$ROOT/docs" "$STAGING/docs"
cp "$ROOT/README.md" "$STAGING/README.md"
cp "$ROOT/LICENSE" "$STAGING/LICENSE"

find "$STAGING" -name ".DS_Store" -delete
rm -rf "$STAGING/NativeHost/.build"

(cd "$DIST" && zip -qr "$NAME.zip" "$NAME")
echo "$DIST/$NAME.zip"

