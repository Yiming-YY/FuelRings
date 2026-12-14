#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
if ! command -v python3 >/dev/null 2>&1; then
  echo "ERROR: python3 is required for atomic installation." >&2
  exit 1
fi

exec python3 -IB "$ROOT_DIR/scripts/install_app.py"
