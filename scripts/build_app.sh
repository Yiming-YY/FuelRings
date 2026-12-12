#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

if ! command -v python3 >/dev/null 2>&1; then
  echo "ERROR: python3 is required to generate FuelRings.xcodeproj and inspect signing certificates." >&2
  exit 1
fi

if [ -z "${DEVELOPER_DIR:-}" ]; then
  SELECTED_DIR="$(xcode-select -p 2>/dev/null || true)"
  if [[ "$SELECTED_DIR" == *.app/Contents/Developer* ]] && [ -d "$SELECTED_DIR" ]; then
    DEVELOPER_DIR="$SELECTED_DIR"
  else
    DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
  fi
fi
export DEVELOPER_DIR
export BUNDLE_ID_PREFIX="${BUNDLE_ID_PREFIX:-com.fuelrings}"

if [ -z "${CODE_SIGN_IDENTITY:-}" ]; then
  CODE_SIGN_IDENTITY="$(security find-identity -v -p codesigning | awk '/Apple Development/{print $2; exit}' || true)"
fi

if [ -z "${DEVELOPMENT_TEAM:-}" ] && [ -n "${CODE_SIGN_IDENTITY:-}" ]; then
  DEVELOPMENT_TEAM="$(python3 - "$CODE_SIGN_IDENTITY" <<'PYTHON' || true
import re
import subprocess
import sys

identity = sys.argv[1].strip().lower()
raw = subprocess.check_output(
    ["security", "find-certificate", "-a", "-Z", "-p", "-c", "Apple Development"],
    text=True,
    stderr=subprocess.DEVNULL,
)

for block in re.split(r"(?=SHA-1 hash:\s*[0-9A-Fa-f]+)", raw):
    sha_match = re.search(r"SHA-1 hash:\s*([0-9A-Fa-f]+)", block)
    pem_match = re.search(r"-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----", block, re.S)
    if not pem_match:
        continue
    sha = sha_match.group(1).lower() if sha_match else ""
    pem = pem_match.group(0)
    try:
        subject = subprocess.check_output(
            ["openssl", "x509", "-noout", "-subject", "-nameopt", "RFC2253"],
            input=pem,
            text=True,
            stderr=subprocess.DEVNULL,
        ).strip()
    except subprocess.CalledProcessError:
        continue
    if identity == sha or identity in subject.lower():
        ou_match = re.search(r"OU=([A-Z0-9]+)", subject)
        if ou_match:
            print(ou_match.group(1))
            sys.exit(0)
PYTHON
)"
fi

if [ -z "${CODE_SIGN_IDENTITY:-}" ] || [ -z "${DEVELOPMENT_TEAM:-}" ]; then
  cat >&2 <<'MSG'
ERROR: No local "Apple Development" signing certificate found in Keychain.
macOS WidgetKit extensions require a valid Apple Development certificate (a free Personal Team Apple ID in Xcode Settings -> Accounts works).
You can also specify credentials explicitly:
  DEVELOPMENT_TEAM=<YOUR_TEAM_ID> CODE_SIGN_IDENTITY="<CERT_SHA1_OR_NAME>" ./scripts/build_app.sh
MSG
  exit 1
fi

export CODE_SIGN_IDENTITY DEVELOPMENT_TEAM

echo "1. Ensuring AppIcon.icns..."
if [ ! -f "$ROOT_DIR/AppConfig/AppIcon.icns" ]; then
  swift "$ROOT_DIR/scripts/generate_app_icon.swift"
fi

echo "2. Generating FuelRings.xcodeproj..."
python3 "$ROOT_DIR/scripts/generate_xcodeproj.py" \
  --team "$DEVELOPMENT_TEAM" \
  --identity "$CODE_SIGN_IDENTITY" \
  --bundle-prefix "$BUNDLE_ID_PREFIX"

echo "3. Building FuelRings.app + FuelRingsWidget.appex (Release)..."
xcodebuild \
  -project FuelRings.xcodeproj \
  -scheme FuelRings \
  -configuration Release \
  -derivedDataPath .build/xcode \
  build

BUILT_APP="$ROOT_DIR/.build/xcode/Build/Products/Release/FuelRings.app"
DIST_APP="$ROOT_DIR/dist/FuelRings.app"

rm -rf "$DIST_APP"
mkdir -p "$ROOT_DIR/dist"
cp -R "$BUILT_APP" "$DIST_APP"

# Unregister & remove intermediate build product so PlugInKit never keeps a duplicate .build/xcode entry.
pluginkit -r "$BUILT_APP/Contents/PlugIns/FuelRingsWidget.appex" 2>/dev/null || true
rm -rf "$BUILT_APP"

echo "4. Verifying embedded WidgetKit extension, icon & code signature..."
if [ ! -d "$DIST_APP/Contents/PlugIns/FuelRingsWidget.appex" ]; then
  echo "ERROR: FuelRingsWidget.appex not embedded!" >&2
  exit 1
fi
if [ ! -f "$DIST_APP/Contents/Resources/AppIcon.icns" ]; then
  echo "ERROR: AppIcon.icns missing from bundle Resources!" >&2
  exit 1
fi

codesign --verify --deep --strict "$DIST_APP"

echo "Done: $DIST_APP"
