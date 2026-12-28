#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/pc-agent/src/OrcaPcAgent"
VERSION="2.0.0"
ARCH="amd64"
: "${ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64:?Set ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64 before building}"
command -v dotnet >/dev/null || { echo 'Install .NET 8 SDK first.' >&2; exit 1; }
command -v dpkg-deb >/dev/null || { echo 'Install dpkg-dev first: sudo apt install dpkg-dev' >&2; exit 1; }
python3 - "$APP/LeasePublicKey.g.cs" "$ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64" <<'PY'
import sys
path, key = sys.argv[1:]
if not key.strip() or '"' in key: raise SystemExit('Invalid public key value')
with open(path, 'w') as f:
    f.write('namespace OrcaPcAgent;\ninternal static class LeasePublicKey { public const string SpkiBase64 = "' + key.strip() + '"; }\n')
PY
PUBLISH="$ROOT/artifacts/linux-x64"
PKG="$ROOT/artifacts/debroot"
rm -rf "$PUBLISH" "$PKG"
mkdir -p "$PUBLISH" "$PKG/opt/orca/pc-agent" "$PKG/usr/share/applications" "$PKG/etc/xdg/autostart" "$PKG/DEBIAN"
dotnet restore "$APP"
dotnet publish "$APP" -c Release -r linux-x64 --self-contained true \
  -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -o "$PUBLISH"
cp -a "$PUBLISH/." "$PKG/opt/orca/pc-agent/"
cat > "$PKG/DEBIAN/control" <<CONTROL
Package: orca-pc-agent
Version: $VERSION
Section: utils
Priority: optional
Architecture: $ARCH
Maintainer: ORCA Team
Depends: libx11-6, libice6, libsm6, libfontconfig1
Description: ORCA PC financing and daily access agent
 Cross-platform ORCA device enrollment, signed offline lease and payment client.
CONTROL
cat > "$PKG/usr/share/applications/orca-pc-agent.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=ORCA PC Agent
Comment=ORCA PC financing device enrollment and access
Exec=/opt/orca/pc-agent/ORCA-PC-Agent
Terminal=false
Categories=Utility;System;
DESKTOP
cp "$PKG/usr/share/applications/orca-pc-agent.desktop" "$PKG/etc/xdg/autostart/orca-pc-agent.desktop"
mkdir -p "$ROOT/artifacts"
dpkg-deb --build --root-owner-group "$PKG" "$ROOT/artifacts/orca-pc-agent_${VERSION}_${ARCH}.deb"
echo "DEB created: $ROOT/artifacts/orca-pc-agent_${VERSION}_${ARCH}.deb"
