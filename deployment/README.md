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
PESAPAL_ENV=sandbox
PESAPAL_CONSUMER_KEY=<sandbox-consumer-key>
PESAPAL_CONSUMER_SECRET=<sandbox-consumer-secret>
PESAPAL_IPN_URL=https://api.orca.example.com/api/payments/pesapal/ipn
PESAPAL_IPN_ID=<optional-existing-ipn-id>
PESAPAL_CALLBACK_URL=https://api.orca.example.com/api/payments/pesapal/callback
PESAPAL_CURRENCY=TZS
PESAPAL_COUNTRY_CODE=TZ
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

Installable APK output:
`frontend/build/app/outputs/flutter-apk/app-release.apk`

For Pesapal sandbox checkout, configure the backend with sandbox keys and the
public HTTPS `PESAPAL_IPN_URL` at
`https://<api-host>/api/payments/pesapal/ipn`; the backend registers it with
Pesapal on the first checkout. The app calls the ORCA backend;
Pesapal credentials must never be placed in Flutter build arguments or the APK.
Use a real HTTPS API URL for a device build. The Android emulator can reach a
development backend at `http://10.0.2.2:3000/api`.

The current Android release variant uses the debug signing key for local
testing. Configure a private release keystore before distributing a production
APK.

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
