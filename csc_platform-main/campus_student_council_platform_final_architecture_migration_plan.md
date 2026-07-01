# Campus Student Council Platform — Flutter-first Final Architecture & Migration Plan

> Production-ready architecture and migration plan optimized for a Flutter web + mobile frontend. Includes failover, database migration, Firebase cost mitigation, CI/CD, and Flutter-specific code and project structure.

---

## 1. Executive Summary
This document replaces the previous React-focused content with a **Flutter-first architecture**. It assumes:
- Frontend: **Flutter** for Android, iOS, and Web (single codebase)
- Auth & Notifications: **Firebase Auth + FCM** (minimal usage)
- Primary data: **PostgreSQL** (recommended) or MySQL
- File storage: **S3 / DigitalOcean Spaces / Firebase Storage (mirror)**
- Hosting: Campus server (primary) + Cloud backup (failover)

Goals:
- Keep the campus server for low-latency internal access
- Provide automatic cloud failover on outage
- Reduce Firebase costs by moving heavy reads/writes to SQL
- Provide concrete Flutter patterns, folder structure, and CI/CD

---

## 2. High-level Architecture (Flutter-first)

```
  [Flutter Web]   [Flutter Android/iOS]
        \             /
         \           /
          --> [Cloudflare + DNS Failover] <---
                    |         |
       healthy ->   |         | -> failover
                    v         v
         [Campus LB/Proxy]   [Cloud LB/Proxy]
             |                     |
   [Backend API (Campus)]   [Backend API (Cloud)]
             |                     |
 [Primary SQL DB (Campus)] [Replica SQL DB (Cloud)]
             |                     |
 [Object Storage (S3/Spaces) — single source of truth]

Auth: Firebase Auth (global)
Notifications: FCM (global)

Offline cache: Hive / Drift / sqflite (on-device)
```

Notes:
- Flutter clients use a single codebase and environment configs to point at campus or cloud API.
- File uploads use pre-signed URLs; backend only issues pre-signed tokens and records metadata in SQL.

---

## 3. Flutter App: Project Structure & Packages

### Suggested project layout (feature-first)
```
/lib
  /core
    /services        # API clients, auth, storage helpers
    /utils
    /models
  /features
    /auth           # login, profile, roles
    /events         # calendar, event detail, attendance
    /tasks          # tasks, comments, progress
    /voting         # polls & survey UI
    /files          # upload, list, download
    /announcements
    /analytics
  /shared          # widgets, themes, constants
  main.dart
```

### Recommended packages
- state management: **riverpod** or **bloc** (Riverpod recommended for simplicity & testability)
- http client: **dio** (with interceptors for auth & retries)
- local cache DB: **drift (moor)** or **hive** for simple key-value cache
- file picker: **file_picker**
- image handling: **image_cropper**, **flutter_image_compress**
- firebase: **firebase_auth**, **firebase_messaging**, **firebase_core**
- background tasks: **workmanager** (Android), **flutter_local_notifications** (iOS & Android)
- secure storage: **flutter_secure_storage** for tokens
- environment: **flutter_dotenv** or build flavors

---

## 4. Authentication & Authorization
- Use **Firebase Auth** for user identity (email/password, SSO if needed). Use JWTs or custom tokens when your backend needs to verify the user.
- Flow: Firebase Auth issues ID token → Flutter client sends ID token to backend → Backend validates token with Firebase Admin SDK and issues its own short-lived JWT if needed.
- Roles & permissions are stored in SQL (user_roles table). Keep role checks server-side.

---

## 5. File Uploads (pre-signed URL pattern)
**Why:** Avoids exposing storage credentials and keeps file storage centralized in cloud object storage.

### Flow
1. Flutter client requests a pre-signed URL from backend: `POST /api/files/presign` with filename and mime-type.
2. Backend validates auth & permission, generates pre-signed PUT URL from S3 or Spaces, and returns it with a temporary `file_id`.
3. Flutter PUTs the file to the pre-signed URL directly.
4. On success, client notifies backend: `POST /api/files/complete` with `file_id`, `etag`, `size`.
5. Backend records metadata in SQL (uploader_id, url, checksum, linked_event_id).

### Flutter snippet (high-level)
```dart
// request presign
final presign = await api.post('/files/presign', data: {'name': name, 'type': mime});
// upload
await dio.put(presign['url'], data: fileBytes, options: Options(headers: {'Content-Type': mime}));
// notify backend
await api.post('/files/complete', data: {'file_id': presign['id'], 'etag': response.headers['etag']});
```

---

## 6. Offline & Caching Strategy (important for campus apps)
- Cache commonly-read lists (events, announcements, tasks) in Drift/Hive with versioning.
- Implement stale-while-revalidate: show cached data immediately, then refresh in background.
- Queue writes (attendance, file uploads, survey responses) locally; sync when network restored.
- Exponential backoff + retry for network operations.

---

## 7. Backend API (Node.js / Django) — Flutter-friendly patterns
- Use JSON REST API with consistent error codes. Consider GraphQL if clients need flexible queries.
- JWT auth: accept Firebase ID token, validate server-side, and optionally mint short-lived backend JWT.
- Endpoints optimized for mobile: paginated lists, lightweight payloads, optional fields via query params.
- Provide endpoints for pre-signed uploads and bulk data sync (delta endpoints since timestamp).
- `GET /health` to return `{status: 'ok', db: 'ok', replicationLag: 0}` for health checks.

---

## 8. Database Design (high level)
Use PostgreSQL (recommended). Keep schema normalized for core entities.

### Key tables (examples)
- users (id, firebase_uid, email, name, role_id, profile_meta)
- roles (id, name)
- events (id, title, start, end, location, organizer_id)
- event_attendance (id, event_id, user_id, status, checked_in_at)
- announcements (id, title, body, author_id, pinned, archived_at)
- tasks (id, title, description, assignee_id, status, due_date)
- votes (id, poll_id, user_id, option_id, anonymous_bool)
- files (id, url, storage_key, uploader_id, linked_entity, checksum)

Use indexes on foreign keys and frequently searched columns (start date, organizer_id).

---

## 9. Failover & High-level Ops (Campus server down)
Same approach as the generic doc but tuned to Flutter clients:
- Cloudflare load balancing routes to cloud backup when `/health` fails.
- Flutter apps honor DNS and re-resolve endpoints; implement short DNS TTLs (e.g., 60s) for faster flip.
- Cloud DB can be promoted from replica to primary with an automated script.
- Use Sentry/Crashlytics + logging to capture client-side errors during failover.

---

## 10. Firebase Cost Mitigation (Flutter client considerations)
- Limit Firestore usage or avoid Firestore for heavy data. Use SQL for reads/writes.
- Keep Firebase only for Auth + FCM. FCM for notifications is free for typical usage.
- For realtime features, consider using WebSockets from your backend rather than Firestore realtime if scaling costs are a concern.

---

## 11. CI/CD for Flutter (campus + cloud)
### Build & deploy pipeline (GitHub Actions example)
- Workflow 1: `ci.yml` — run tests (unit/widget), static analysis, build artifacts for Android/iOS/Web.
- Workflow 2: `deploy-cloud.yml` — deploy cloud backend and Flutter web build to cloud host (Netlify/Vercel/S3+CloudFront).
- Workflow 3: `deploy-campus.yml` — deploy backend to campus server (SSH deployment) and push mobile builds to internal distribution or Play/App Store.

### Example jobs
- build: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --release`
- web-deploy: `flutter build web` then sync `build/web` to cloud storage behind CDN
- failover smoke test: after cloud deploy, run smoke tests against cloud endpoints before enabling DNS failover

---
7
## 12. Testing & Monitoring
- Client: unit tests (Bloc/Providers), widget tests, integration tests via `integration_test`.
- End-to-end: automated smoke tests that exercise login, event listing, file upload flow.
- Monitoring: Prometheus + Grafana (backend), Sentry or Firebase Crashlytics for Flutter app crashes.
- Alerts: DB replication lag, error rate increase, 5xx responses, storage quota warnings.

---

## 13. Migration Plan (from Firebase-heavy to SQL + Flutter backend)
1. Inventory current Firestore collections and identify heavy-read collections (events, tasks, announcements).
2. Create equivalent SQL schema and migration scripts.
3. Add backend endpoints that mirror Firestore reads (paginated + delta endpoints).
4. Update Flutter client to read from backend endpoints (feature flags to switch between Firestore and backend).
5. Run migration in phases: read-only sync, dual-write (write to Firestore + SQL) for a short period, then cutover to SQL-only.
6. Archive legacy Firestore data if needed.

---

## 14. Security & Best Practices
- Validate Firebase ID tokens server-side and never trust client role information.
- Use HTTPS and enable HSTS. Terminate TLS at CDN or Load Balancer.
- Use short-lived pre-signed URLs for uploads; enforce content-type and size limits.
- Encrypt backups and use role-based access control for admin tools.

---

## 15. Deployment & Failover Checklist (Flutter-specific)
- [ ] Short DNS TTL set (60s)
- [ ] Cloudflare health checks configured for `/health`
- [ ] Flutter client respects configurable `API_BASE_URL` and retries on network failure
- [ ] Pre-signed upload endpoints tested end-to-end
- [ ] Background sync tested (workmanager) for queued uploads and attendance
- [ ] Crash reporting (Sentry/Crashlytics) enabled for all builds
- [ ] Smoke tests and failover drill passed

---

## 16. Next Steps I can do for you (pick any)
- Generate a Flutter starter repo scaffold with Riverpod + Firebase Auth + presigned upload example
- Produce GitHub Actions workflows for CI/CD and failover smoke tests
- Create SQL schema DDL and migration scripts for all features
- Generate example backend endpoints (Node.js Express or Django REST) for presign, auth verification, and delta-sync

Tell me which one you want and I’ll generate it.

