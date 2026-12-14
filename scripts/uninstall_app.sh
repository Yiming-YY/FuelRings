#!/usr/bin/env bash
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "Run as the user who installed FuelRings, without sudo." >&2
  exit 1
fi

# Run independently of SwiftPM, Xcode project generation and signing credentials.
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT_DIR/Sources/FuelRingsUninstall"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/FuelRings-uninstall.XXXXXXXX")"
trap 'rm -rf -- "$WORK"' EXIT
/usr/bin/xcrun swiftc -swift-version 6 -module-cache-path "$WORK/modules" \
  "$SRC/Uninstall.swift" "$SRC/main.swift" -o "$WORK/FuelRingsUninstall"
"$WORK/FuelRingsUninstall" "$@"
