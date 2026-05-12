#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOST_NAME="com.chrome2airplay.host"
EXTENSION_ID="bpabgkemhnlbdchpaicgoambecabhbdo"
HOST_DIR="$HOME/Library/Application Support/Google/Chrome/NativeMessagingHosts"
HOST_MANIFEST="$HOST_DIR/$HOST_NAME.json"

swift build \
  --package-path "$ROOT/NativeHost" \
  --configuration release

HOST_BINARY="$ROOT/NativeHost/.build/release/Chrome2AirplayHost"
chmod +x "$HOST_BINARY"
mkdir -p "$HOST_DIR"

python3 - "$HOST_BINARY" "$HOST_MANIFEST" "$HOST_NAME" "$EXTENSION_ID" <<'PY'
import json
import sys
from pathlib import Path

binary, manifest, host_name, extension_id = sys.argv[1:5]
data = {
    "name": host_name,
    "description": "Chrome2Airplay native messaging host",
    "path": binary,
    "type": "stdio",
    "allowed_origins": [f"chrome-extension://{extension_id}/"],
}
Path(manifest).write_text(json.dumps(data, indent=2) + "\n")
PY

echo "Installed native host manifest: $HOST_MANIFEST"
echo "Load unpacked Chrome extension from: $ROOT/extension"
