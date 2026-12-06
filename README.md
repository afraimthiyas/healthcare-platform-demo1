# healthcare-platform-demo1# CarePortal: healthcare platform demo

NestJS REST API, Next.js frontend, PostgreSQL, TypeScript.

**This is a demo with fictional data.** Do not enter real patient information. It is not HIPAA compliant or certified.

## Run it

You need [Node.js](https://nodejs.org) 22.12 or newer. There is no database to install.

In the unzipped folder, open a terminal (in VS Code: Terminal > New Terminal):

```bash
npm install
npm run build
npm start
```

Open <http://localhost:3000> and click **Patient**, **Provider** or **Admin**. Stop with `Ctrl+C`.

The demo uses [PGlite](https://pglite.dev), an in-memory build of PostgreSQL, so data resets on each restart.

- If Windows PowerShell blocks `npm`, use Command Prompt instead.
- If port 3000 is busy, create a file named `.env` containing `PORT=3001`.

| Sample account | Email | Password |
|---|---|---|
| Patient | `patient@demo.test` | `DemoPass123!` |
| Provider | `doctor@demo.test` | `DemoPass123!` |
| Admin | `admin@demo.test` | `DemoPass123!` |

## Run with Docker

This runs the app with a real PostgreSQL database. You need [Docker Desktop](https://www.docker.com/products/docker-desktop/) running, and Node.js for the first command.

```bash
node scripts/create-env.mjs
docker compose up --build
```

Open <http://localhost:3000>. The sample accounts above work here too.

- The first command writes random secrets to `.env`.
- Data is kept between restarts. To start again with fresh sample data, run `docker compose down -v`, then `docker compose up --build`.
- If you delete `.env`, run `docker compose down -v` too, because the old database needs the old secrets.
- Stop `npm start` first if it is running, because both use port 3000.

To see that clinical notes are stored encrypted, run this in a second terminal:

```bash
docker compose exec database psql -U careportal -d careportal -c "SELECT kind, left(content_encrypted, 50) AS stored_value FROM medical_records"
```

## Screenshots

| | |
|---|---|
| ![Sign in](screenshots/01-sign-in.png) | ![Patient dashboard](screenshots/02-patient-dashboard.png) |
| ![Provider dashboard](screenshots/03-provider-dashboard.png) | ![Admin dashboard](screenshots/04-admin-dashboard.png) |

## What it does

- **Patient:** sign-up, profile, booking from provider availability, cancellations, medical records, in-app confirmations and reminders
- **Provider:** schedule, working hours, patient list, diagnoses, medications and clinical notes
- **Admin:** provider approval, activating and deactivating users, platform counts, audit trail
- **Interoperability:** patient demographics as an HL7 FHIR R4 `Patient` resource

## Security measures in the code

| Measure | Where (`backend/src`) |
|---|---|
| Passwords hashed with scrypt and a unique salt | `common/passwords.ts` |
| 30-minute sessions in an HttpOnly, SameSite=Strict cookie, ended on sign-out or deactivation | `auth/` |
| Role checks on routes | `auth/guards.ts` |
| Patient-level access: providers open only charts of patients who have an appointment with them; admins cannot open records | `records/records.service.ts` |
| Clinical record text encrypted with AES-256-GCM and bound to the patient | `common/crypto.service.ts` |
| Audit trail of sign-ins, record views, changes and refused record access | `common/audit.service.ts` |
| Double booking blocked by the database | `database/schema.ts` |
| Input validation, parameterised SQL, sign-in rate limit, security headers, no caching of API responses | `app.factory.ts` and the DTO files |

## Not included (needed before real use)

- Multi-factor sign-in, email verification and password reset
- Document upload and storage
- Email or SMS reminders (reminders are in-app only)
- HL7 v2 interfaces and EHR integrations
- Encryption of names, contact details and appointments at field level, managed keys and key rotation
- Tamper-evident audit storage, backups, retention rules and database migrations
- HTTPS, AWS deployment, CI/CD and monitoring
- Multiple clinic time zones
- HIPAA compliance, which also needs Business Associate Agreements, a risk assessment and organisational policies

## Tests

```bash
npm test
```

22 API tests cover access control, encryption, booking conflicts, reminders, provider approval and session handling.

## Use your own PostgreSQL server (without Docker for the app)

1. Copy `.env.example` to `.env`.
2. Fill in `DATABASE_URL`, `JWT_SECRET`, `DATA_KEY`, `ADMIN_EMAIL` and `ADMIN_PASSWORD`.
3. Run `npm run build`, then `npm start`.

Keep `DATA_KEY` safe. Records encrypted with it cannot be read without it. With `npm start`, sample data is loaded into a server database only if you set `SEED_DEMO=true`.

## API

| Method and path | Who can use it |
|---|---|
| `POST /api/auth/register`, `POST /api/auth/login` | Anyone |
| `GET /api/health` | Anyone |
| `GET /api/auth/me`, `POST /api/auth/logout` | Signed in |
| `GET, PATCH /api/profile` | Signed in (own profile) |
| `GET /api/doctors`, `GET /api/doctors/:id/slots?date=` | Signed in |
| `GET /api/notifications`, `POST /api/notifications/read-all` | Signed in (own) |
| `GET /api/appointments` | Patient or provider (own) |
| `POST /api/appointments` | Patient |
| `PATCH /api/appointments/:id/cancel` | The patient or provider involved |
| `GET, PUT /api/availability` | Provider |
| `GET /api/patients` | Provider (own patients) |
| `GET /api/patients/:id/records` | That patient or their provider |
| `POST /api/patients/:id/records` | Their provider |
| `GET /api/fhir/Patient/:id` | That patient or their provider |
| `GET /api/admin/stats`, `/users`, `/audit` | Admin |
| `PATCH /api/admin/users/:id/approve`, `/active` | Admin |

## Layout

```
backend/            NestJS API: auth, appointments, records, notifications, admin, tests
frontend/           Next.js pages, exported as static files and served by the API
scripts/            Creates the secrets Docker needs
Dockerfile          Builds the app image
docker-compose.yml  Runs the app and PostgreSQL
```
