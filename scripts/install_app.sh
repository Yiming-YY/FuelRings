#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DIST_APP="$ROOT_DIR/dist/FuelRings.app"
DEST_APP="/Applications/FuelRings.app"
WIDGET_PATH="Contents/PlugIns/FuelRingsWidget.appex"

if [ ! -d "$DIST_APP/$WIDGET_PATH" ]; then
  echo "ERROR: The built app or its WidgetKit extension is missing. Run ./scripts/build_app.sh first." >&2
  exit 1
fi

echo "1. Verifying the built app and WidgetKit extension..."
/usr/bin/codesign --verify --deep --strict "$DIST_APP"
WIDGET_BUNDLE_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$DIST_APP/$WIDGET_PATH/Contents/Info.plist")"
if [ -z "$WIDGET_BUNDLE_ID" ]; then
  echo "ERROR: The built widget has an empty bundle identifier." >&2
  exit 1
fi

echo "2. Staging the signed app next to the installation..."
STAGING_DIR="$(mktemp -d "$(dirname "$DEST_APP")/.FuelRings-install.XXXXXX")"
trap 'rm -rf -- "$STAGING_DIR"' EXIT
STAGED_APP="$STAGING_DIR/FuelRings.app"
/usr/bin/ditto "$DIST_APP" "$STAGED_APP"
/usr/bin/codesign --verify --deep --strict "$STAGED_APP"

echo "3. Installing to $DEST_APP..."
# A same-volume swap keeps the previous bundle intact if replacement fails.
python3 - "$STAGED_APP" "$DEST_APP" <<'PYTHON'
import ctypes
import os
import sys

staged, destination = sys.argv[1:]
rename = ctypes.CDLL(None, use_errno=True).renamex_np
rename.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_uint]
rename.restype = ctypes.c_int

RENAME_SWAP = 0x00000002
RENAME_EXCL = 0x00000004
flags = RENAME_SWAP if os.path.lexists(destination) else RENAME_EXCL
if rename(os.fsencode(staged), os.fsencode(destination), flags):
    raise SystemExit(f"ERROR: App replacement failed: {os.strerror(ctypes.get_errno())}")
PYTHON

killall FuelRings FuelRingsWidget 2>/dev/null || true
if [ -d "$STAGED_APP/$WIDGET_PATH" ]; then
  pluginkit -r "$STAGED_APP/$WIDGET_PATH" 2>/dev/null || true
fi
pluginkit -r "$ROOT_DIR/.build/xcode/Build/Products/Release/FuelRings.app/$WIDGET_PATH" 2>/dev/null || true
pluginkit -r "$DIST_APP/$WIDGET_PATH" 2>/dev/null || true

echo "4. Registering app and WidgetKit extension..."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f -R -trusted "$DEST_APP"
pluginkit -a "$DEST_APP/$WIDGET_PATH"
pluginkit -e use -i "$WIDGET_BUNDLE_ID"

echo "5. Refreshing macOS WidgetKit catalog..."
killall chronod NotificationCenter 2>/dev/null || true
sleep 1

echo "6. Launching FuelRings..."
open "$DEST_APP"
pluginkit -m -v -i "$WIDGET_BUNDLE_ID" || true
