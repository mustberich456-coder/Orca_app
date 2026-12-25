# ORCA Financing Project

A modular, scalable PC financing platform with:

- **Frontend** (Flutter) — Customer and admin Flutter client under `frontend/`
- **Backend** (Node.js) — API service placeholder under `backend/`
- **Database** — SQL migrations under `database/migrations/`
- **PC Agent** (.NET Avalonia) — Windows/Linux desktop agent under `pc-agent/`
- **Deployment** — Nginx config and scripts under `deployment/`
- **Scripts** — Build and automation scripts under `scripts/`

## Directory Structure

```
Orca_app/
├── frontend/              # Flutter mobile application
│   ├── lib/
│   │   ├── main.dart      # App entry point
│   │   ├── app.dart       # App widget (MaterialApp)
│   │   ├── core/          # Config, constants, network, theme, localization, storage, utils
│   │   ├── features/      # Feature-based modules (auth, dashboard, customers, devices, financing, payments, reports, settings, search)
│   │   └── shared/        # Shared models, services, widgets
│   ├── assets/            # Images, fonts
│   └── pubspec.yaml       # Flutter dependencies
├── backend/               # Node.js API (placeholder)
├── database/              # SQL migrations
├── pc-agent/              # .NET Avalonia desktop agent
│   ├── src/OrcaPcAgent/
│   └── scripts/
├── deployment/            # Deployment configs
├── scripts/               # Build and automation scripts
│   ├── autostart/
│   ├── build-all.sh
│   ├── build-linux-deb.sh
│   ├── build-windows.ps1
│   ├── build-windows.sh
│   └── generate-lease-keys.sh
└── README.md
```

## Getting Started (Mobile)

```bash
cd frontend
flutter pub get
flutter run --dart-define=API_URL=https://api.yourdomain.com/api
```

## PC Agent Build

```bash
# Linux DEB
export ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64="..."
./scripts/build-linux-deb.sh

# Windows EXE
export ORCA_LEASE_PUBLIC_KEY_SPKI_BASE64="..."
./scripts/build-windows.sh
```

## Architecture

The frontend follows a feature-based, scalable architecture:

1. **Core** — Configuration, constants, network client, theme, localization, storage, utilities
2. **Shared** — Models, services (API, session), widgets (reusable UI components)
3. **Features** — Auth, Dashboard, Customers, Devices, Financing, Payments, Reports, Settings, Search

Each feature contains: models, screens, controllers, services, and widgets.

No unregistered domain is hardcoded. The API base URL is injected at build time via `--dart-define=API_URL=...` with a localhost fallback.
