#!/usr/bin/env bash
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "Run as the user who installed FuelRings, without sudo." >&2
  exit 1
fi

# Run independently of SwiftPM, Xcode project generation and signing credentials.
if [ -z "${DEVELOPER_DIR:-}" ]; then
  SELECTED_DIR="$(xcode-select -p 2>/dev/null || true)"
  if [[ "$SELECTED_DIR" == *.app/Contents/Developer* ]] && [ -d "$SELECTED_DIR" ]; then
    DEVELOPER_DIR="$SELECTED_DIR"
  elif [ -d "/Applications/Xcode.app/Contents/Developer" ]; then
    DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
  fi
  if [ -n "${DEVELOPER_DIR:-}" ]; then
    export DEVELOPER_DIR
  fi
fi

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT_DIR/Sources/FuelRingsUninstall"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/FuelRings-uninstall.XXXXXXXX")"
trap 'rm -rf -- "$WORK"' EXIT
/usr/bin/xcrun swiftc -swift-version 6 -module-cache-path "$WORK/modules" \
  "$SRC/Uninstall.swift" "$SRC/main.swift" -o "$WORK/FuelRingsUninstall"
"$WORK/FuelRingsUninstall" "$@"
