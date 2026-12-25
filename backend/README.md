# ORCA Backend (Node.js + Express)

This directory contains the backend API service for the ORCA Financing
platform. The current development baseline uses Node's built-in HTTP server
and an in-memory store so the API can run without external dependencies.
Replace the store with the PostgreSQL adapter before production deployment.

## Structure

```
backend/
├── src/
│   ├── index.js          # App entry point
│   ├── config/           # Environment configuration
│   ├── controllers/      # Route controllers
│   ├── routes/           # API route definitions
│   ├── services/         # Business logic services
│   ├── middleware/       # Auth, error handling, validation
│   ├── models/           # Database models
│   └── utils/            # Helpers
├── .env                  # Environment variables (not committed)
├── package.json          # Node.js dependencies
└── README.md             # Backend documentation
```

## API Contracts (as expected by the mobile app)

### Auth
- `POST /api/auth/login` - phone + password -> `{ token, user }`
- `POST /api/auth/register` - full_name, phone, email, password

### Customer
- `GET /api/devices` - list of devices
- `GET /api/loans` - list of loans
- `GET /api/payments/history` - payment history
- `POST /api/payments/request` - loan_id, amount -> `{ reference, status }`

### Admin
- `GET /api/admin/summary` - dashboard stats
- `GET /api/admin/users?limit=&offset=` - paginated users
- `GET /api/admin/devices` - all devices
- `GET /api/admin/payments` - all transactions
- `GET /api/admin/users/:id/identity?reveal=` - identity document
- `PATCH /api/admin/users/:id` - set role
- `DELETE /api/admin/users/:id` - delete user
- `DELETE /api/admin/devices/:id` - delete device
- `POST /api/admin/devices` - register PC + create loan

### Agent (PC Agent)
- `POST /agent/v1/enroll` - device enrollment
- `GET /agent/v1/state` - agent state
- `POST /agent/v1/payments` - start payment
- `GET /agent/v1/payments/:id` - payment status

## Environment Variables

```
API_BASE_URL=https://api.orca.example.com/api
PORT=3000
DB_HOST=localhost
DB_PORT=5432
DB_NAME=orca
DB_USER=orca
DB_PASSWORD=change-me
JWT_SECRET=change-me
ORCA_LEASE_PRIVATE_KEY_PEM=-----BEGIN EC PRIVATE KEY-----
...
ORCA_LEASE_KEY_ID=orca-lease-2026-01
```

## Setup

```bash
cd backend
cp .env.example .env
npm run dev
```

Development credentials are available in `src/app.js` and should be replaced
with hashed passwords and database-backed users before production use.
