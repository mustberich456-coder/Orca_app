#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/pc-agent/src/OrcaPcAgent"
: "${ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64:?Set ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64 before building}"
command -v dotnet >/dev/null || { echo 'Install .NET 8 SDK first.' >&2; exit 1; }
python3 - "$APP/LeasePublicKey.g.cs" "$ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64" <<'PY'
import sys
path, key = sys.argv[1:]
if not key.strip() or '"' in key: raise SystemExit('Invalid public key value')
with open(path, 'w') as f:
    f.write('namespace OrcaPcAgent;\ninternal static class LeasePublicKey { public const string SpkiBase64 = "' + key.strip() + '"; }\n')
PY
OUT="$ROOT/artifacts/windows-x64"
rm -rf "$OUT"
dotnet restore "$APP"
dotnet publish "$APP" -c Release -r win-x64 --self-contained true \
  -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -o "$OUT"
echo "Windows application created: $OUT/ORCA-PC-Agent.exe"
