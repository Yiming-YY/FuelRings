#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DIST_APP="$ROOT_DIR/dist/FuelRings.app"
DEST_APP="/Applications/FuelRings.app"
BUNDLE_ID_PREFIX="${BUNDLE_ID_PREFIX:-com.fuelrings}"
WIDGET_BUNDLE_ID="${BUNDLE_ID_PREFIX}.FuelRings.widget"

if [ ! -d "$DIST_APP" ]; then
  echo "ERROR: $DIST_APP not found. Run ./scripts/build_app.sh first." >&2
  exit 1
fi

echo "1. Stopping existing FuelRings & FuelRingsWidget processes..."
killall FuelRings FuelRingsWidget QuotaRings QuotaRingsWidget 2>/dev/null || true
sleep 1

echo "2. Removing stale PlugInKit registrations..."
if [ -d "/Applications/QuotaRings.app" ]; then
  pluginkit -r "/Applications/QuotaRings.app/Contents/PlugIns/QuotaRingsWidget.appex" 2>/dev/null || true
  rm -rf "/Applications/QuotaRings.app"
fi
if [ -d "$DEST_APP/Contents/PlugIns/FuelRingsWidget.appex" ]; then
  EXISTING_WIDGET_ID="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$DEST_APP/Contents/PlugIns/FuelRingsWidget.appex/Contents/Info.plist" 2>/dev/null || true)"
  pluginkit -r "$DEST_APP/Contents/PlugIns/FuelRingsWidget.appex" 2>/dev/null || true
  if [ -n "${EXISTING_WIDGET_ID:-}" ] && [ "$EXISTING_WIDGET_ID" != "$WIDGET_BUNDLE_ID" ]; then
    echo "   Cleaned previous widget ID: $EXISTING_WIDGET_ID"
  fi
fi
pluginkit -r "$ROOT_DIR/.build/xcode/Build/Products/Release/FuelRings.app/Contents/PlugIns/FuelRingsWidget.appex" 2>/dev/null || true
pluginkit -r "$DIST_APP/Contents/PlugIns/FuelRingsWidget.appex" 2>/dev/null || true

echo "3. Installing to $DEST_APP..."
rm -rf "$DEST_APP"
cp -R "$DIST_APP" "$DEST_APP"

echo "4. Registering app and WidgetKit extension..."
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f -R -trusted "$DEST_APP"
pluginkit -a "$DEST_APP/Contents/PlugIns/FuelRingsWidget.appex"
pluginkit -e use -i "$WIDGET_BUNDLE_ID"

echo "5. Refreshing macOS WidgetKit catalog (chronod & NotificationCenter)..."
killall chronod NotificationCenter 2>/dev/null || true
sleep 1

echo "6. Launching FuelRings..."
open "$DEST_APP"
sleep 1

echo "7. Active PlugInKit registrations:"
pluginkit -m -v -i "$WIDGET_BUNDLE_ID" || true
