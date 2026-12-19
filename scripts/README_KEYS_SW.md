# ORCA Lease Signing Keys

1. Run `scripts/generate-lease-keys.sh` once in a trusted workstation or on the backend host.
2. Copy `orca-lease-private.pem` to the backend host only. Store it outside the web root with permissions `600`.
3. Set `ORCA_LEASE_PRIVATE_KEY_PEM` in the backend service environment. In a dotenv file, use a quoted value with `\n` escapes or configure a systemd EnvironmentFile with the PEM contents safely.
4. Copy the contents of `orca-lease-public-spki-base64.txt` into the build environment variable `ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64`.
5. Build the Windows and Linux agents. The public key is embedded in the clients; the private key must never be embedded or committed.
6. Keep the key ID stable (`ORCA_LEASE_KEY_ID=orca-lease-2026-01`) until you intentionally rotate keys and release clients with the new public key.

Back up the private key securely. If it is lost, existing signed leases remain verifiable by existing clients, but the server cannot issue new leases until a new key and matching client release are configured.
