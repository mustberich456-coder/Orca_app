# ORCA Financing mobile app

This is the Flutter customer/admin app. Build it from this directory:

For an Android emulator with the backend running on port 3000:

```bash
flutter build apk --debug --dart-define=API_URL=http://10.0.2.2:3000/api
```

For a deployed backend/device build:

```bash
flutter pub get
flutter build apk --dart-define=API_URL=https://<your-api-host>/api
```

The debug and release APKs are written to
`build/app/outputs/flutter-apk/app-debug.apk` and
`build/app/outputs/flutter-apk/app-release.apk`, respectively.
Pesapal keys belong only in the backend environment; the app opens the
backend-created Pesapal checkout URL and retrieves verified payment status.
See [deployment setup](../deployment/README.md) for backend and sandbox
configuration.
