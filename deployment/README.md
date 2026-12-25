# ORCA Deployment Configuration

## Nginx Configuration

See `deployment/nginx/` for the reverse proxy configuration template.

## Deployment Scripts

See `deployment/scripts/` for CI/CD deployment scripts.

## Environment Variables for Production

```
API_URL=https://api.orca.example.com/api
PORT=3000
NODE_ENV=production
JWT_SECRET=<generate-secure-secret>
DB_HOST=<database-host>
DB_PORT=5432
DB_NAME=orca
DB_USER=<db-user>
DB_PASSWORD=<db-password>
ORCA_LEASE_PRIVATE_KEY_PEM=<private-key>
ORCA_LEASE_KEY_ID=orca-lease-2026-01
```

## Build Commands

### Flutter Mobile
```bash
cd frontend
flutter pub get
flutter build apk --dart-define=API_URL=https://api.orca.example.com/api
```

### PC Agent (Linux DEB)
```bash
export ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64="..."
./scripts/build-linux-deb.sh
```

### PC Agent (Windows)
```bash
export ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64="..."
./scripts/build-windows.sh
```
