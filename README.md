# EcoPoint Mobile

Flutter Android app and REST API for the EcoPoint recycling and waste-bank
project.

## Flutter app

```shell
flutter pub get
flutter run
```

The default API address is `http://10.0.2.2:3000/api/v1` for the Android
emulator. For a physical phone, connect the phone and computer to the same
network and pass the computer's LAN address:

```shell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api/v1
```

Replace `192.168.1.10` with the computer's actual LAN IP. Local HTTP traffic is
allowed only in Android debug builds; use HTTPS for deployed APIs.

For Flutter Web, run the API with the local CORS origins from
`backend/.env.example`, then run:

```shell
flutter run -d chrome
```

The web app uses the browser's current host for the local API address. Set
`--dart-define=API_BASE_URL=...` when using a different API host.

## REST API

Requirements: Node.js 22+, Docker Desktop with its Linux engine running.

```powershell
Set-Location backend
Copy-Item .env.example .env
docker compose up -d db
npm install
npm run dev
```

The API listens on port `3000`. Test it with:

```shell
npm test
```

The values in `.env.example` are for local development only. Replace the
JWT secret and database credentials before deploying. Registration creates
Nasabah accounts linked to one of the seeded partners. To create a Mitra login
for local testing, set all three `INITIAL_PARTNER_USERNAME`,
`INITIAL_PARTNER_EMAIL`, and `INITIAL_PARTNER_PASSWORD` variables in `backend/.env`
before the first server start.

## Current scope

- Onboarding, welcome, login, and registration based on the provided Figma.
- REST API registration and login with PostgreSQL, bcrypt password hashing,
  bearer-token authentication, and rate-limited auth endpoints.
- Access tokens stored using platform secure storage.
- Customer and partner home dashboards with role-based navigation. Operational
  data such as balances, members, and transactions is not available until the
  corresponding API features are implemented.
- Social sign-in and password reset are not connected yet.

## Checks

```shell
flutter analyze
flutter test
```
