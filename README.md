# EKO+ Mobile

Flutter client for the EKO+ REST API.

## Run against the API

The default API URL is `http://localhost:3000`. Override it at build/run time:

```powershell
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000
```

For Android:

- Android Studio emulator: use `http://10.0.2.2:3000` (the emulator's host-machine alias).
- Physical device: use the computer's LAN IP, for example `http://192.168.1.20:3000`. The phone and computer must share a network, the API must listen on an address reachable from the LAN, and the firewall must allow port 3000.

```powershell
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:3000
```

The Android app has Internet access and permits cleartext HTTP for local development. Use HTTPS for deployed environments. The API must allow the Flutter web origin through its CORS configuration when running in Chrome.

## Login and session

The app authenticates with `POST /api/auth/login`, keeps the JWT and the authenticated user/roles/permissions in memory for the active session, and sends the token as `Authorization: Bearer ...`. An HTTP 401 clears the session and returns to login. Profile data and password changes use `/api/auth/me` and `/api/auth/change-password`; password recovery uses `/api/auth/forgot-password` and `/api/auth/reset-password`.

The production app starts with API-backed empty lists; the sample data files are only used by widget tests when `EkoMobileApp(useMockData: true)` is explicitly selected.

## Verify the main flow

1. Start `API_Eko` and confirm `GET http://localhost:3000/health` reports the API and database as up.
2. Run the app using the URL for the selected platform and sign in with `admin@gmail.com` / `admin123`.
3. Open **Mi perfil** from the first Drawer item or the top avatar. Confirm the profile and access history load; save a changed personal field and, separately, test the current/new password fields.
4. In **Roles y Permisos**, create a test role and select only the operational permissions needed for the test (for example `Ver citas`, `Crear citas`, `Ver servicios`, `Ver empleados`, `Ver disponibilidad`, `Ver clientes`, `Crear clientes`, `Ver ventas`, `Crear ventas`). Do not grant role/user administration, edit, delete, or void permissions if you want to test restricted access.
5. In **Gestión de Usuarios**, create a test user with that role. Log out and sign in as the test user; confirm restricted controls are absent and that the allowed sections/actions remain available.
6. Add or select an active client, service, employee, and schedule. In **Gestión de Citas**, create a future appointment and verify it appears with the status and times returned by the API.
7. In **Registro de Ventas**, select the appointment and a payment method. Register a partial amount, verify the remaining balance, then add the remaining amount. The API is the source of truth for the final payment and appointment statuses (`Pagada` and `Atendida`).

## API response conventions

The API uses camelCase fields inside success envelopes, including `usuario`, `roles`, `permisos`, `saldoPendiente`, and `estado`. Errors use `{ "ok": false, "message": "...", "details": ... }` when details are available; the client displays the backend message and handles 401/403 statuses distinctly.
