# Design: backend-pocketbase

## Goal

Add the minimum viable backend so a user can sign in, save a generated app,
load it later, and subscribe to Pro. PocketBase is the runtime — single binary,
SQLite, built-in auth, zero external dependencies.

## Architecture

```
Flutter web app
    │
    ├── AuthRepository ──────► PocketBase /api/collections/users
    │                              (email+password, JWT token)
    │
    ├── ProjectRepository ───► PocketBase /api/collections/projects
    │                              (CRUD on irJson, scoped to auth user)
    │
    └── Stripe Checkout ─────► Stripe hosted page
                                   │
                                   ▼
                              Stripe webhook ──► Vercel function
                                                    │
                                                    ▼
                                               PocketBase REST API
                                               (PATCH user.is_pro)
```

## Data model

### `users` collection (PocketBase built-in)

PocketBase provides this. We add one custom field:

| Field | Type | Notes |
|-------|------|-------|
| `email` | email | built-in, unique |
| `password` | password | built-in, hashed |
| `name` | text | built-in |
| `is_pro` | bool | **custom**, default false |

### `projects` collection

| Field | Type | Notes |
|-------|------|-------|
| `id` | auto | PocketBase UUID |
| `user` | relation → users | owner, cascade delete |
| `name` text | project display name |
| `irJson` text | the Valoric IR document (JSON string) |
| `created_at` datetime | auto |
| `updated_at` datetime | auto |

**Indexes**: `user` (for listing), `updated_at` (for sort).

## Repository layer

### `AuthRepository`

```dart
class AuthRepository {
  Future<String> signIn(String email, String password);  // returns userId
  Future<String> signUp(String name, String email, String password);
  Future<void> signOut();
  String? get currentUserId;  // from stored JWT
  bool get isSignedIn;
}
```

### `ProjectRepository`

```dart
class ProjectRepository {
  Future<String> saveProject(String name, String irJson);  // returns projectId
  Future<List<Project>> listProjects();                     // current user's
  Future<Project> getProject(String id);
  Future<void> updateProject(String id, String name, String irJson);
  Future<void> deleteProject(String id);
}
```

## Stripe integration

1. Flutter creates a Stripe Checkout Session via a small Vercel function
   (`/api/create-checkout-session`). The function stores the `userId` in the
   session metadata.
2. User pays on Stripe's hosted page.
3. Stripe fires `checkout.session.completed` → Vercel function
   (`/api/stripe-webhook`).
4. Webhook verifies the signature, reads `userId` from metadata, and PATCHes
   the PocketBase user record: `is_pro=true`.

## Local development

```yaml
# backend/docker-compose.yml
services:
  pocketbase:
    image: ghcr.io/muchobien/pocketbase:latest
    ports:
      - "8090:8090"
    volumes:
      - ./pb_data:/pb_data
```

```bash
# Start backend
docker compose -f backend/docker-compose.yml up

# Start Flutter (separate terminal)
flutter run -d chrome --dart-define=POCKETBASE_URL=http://localhost:8090
```

## Monorepo layout

```
valoric-flutter/
  backend/
    docker-compose.yml
    pb_data/                    # gitignored SQLite file
    .env                        # Stripe keys, PocketBase admin
  lib/
    src/
      cloud/
        pocketbase_client.dart   # SDK singleton + auth token
        auth_repository.dart
        project_repository.dart
      builder/
        builder_screen.dart      # wired to repositories
  api/                          # Vercel serverless functions
    create-checkout-session.js
    stripe-webhook.js
  test/
    cloud/
      auth_repository_test.dart
      project_repository_test.dart
```

## Verification

- `flutter test` — all existing tests green + new repository tests green
- `flutter analyze` — 0 errors
- Manual: sign in → generate → save → reload page → project loads
- Manual: sign in → click "Go Pro" → Stripe checkout → webhook fires →
  `is_pro=true` in PocketBase
