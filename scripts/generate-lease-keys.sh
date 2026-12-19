#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/secrets}"
mkdir -p "$OUT"
chmod 700 "$OUT"
if [[ -e "$OUT/orca-lease-private.pem" ]]; then
  echo "Refusing to overwrite existing private key: $OUT/orca-lease-private.pem" >&2
  exit 1
fi
openssl ecparam -name prime256v1 -genkey -noout -out "$OUT/orca-lease-private.pem"
openssl pkey -in "$OUT/orca-lease-private.pem" -pubout -out "$OUT/orca-lease-public.pem"
openssl pkey -pubin -in "$OUT/orca-lease-public.pem" -outform DER | base64 -w0 > "$OUT/orca-lease-public-spki-base64.txt"
printf '\n' >> "$OUT/orca-lease-public-spki-base64.txt"
chmod 600 "$OUT/orca-lease-private.pem"
chmod 644 "$OUT/orca-lease-public.pem" "$OUT/orca-lease-public-spki-base64.txt"
echo "Private key: $OUT/orca-lease-private.pem (KEEP SECRET; copy to server only)"
echo "Public key:  $OUT/orca-lease-public-spki-base64.txt (used when building clients)"
echo "Key ID:      orca-lease-2026-01"
