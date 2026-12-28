#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$ROOT/scripts/build-linux-deb.sh"
"$ROOT/scripts/build-windows.sh"
echo "Build outputs are under $ROOT/artifacts/"
echo "Build outputs are under $ROOT/artifacts/"
