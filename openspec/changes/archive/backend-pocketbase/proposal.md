# Proposal: backend-pocketbase

## Why

The kernel (IR → parse → eval → emit) is verified and complete — 174 tests
passing. But the product has no persistence: every refresh wipes the generated
app, and there is no path to payment. A user who builds something valuable
cannot save it, and a user who wants to pay cannot be charged.

The previous backend attempt (Convex) was a big experimental system — org
management, credit ledgers, approval workflows, seat enforcement. None of it was
validated by a single user. It was the opposite of a micro kernel.

This change adds the **minimum viable backend**: PocketBase (single binary,
SQLite, built-in auth) for project persistence and user accounts, plus a single
Stripe webhook for Pro subscriptions. The roundtrip is:

```
sign in → generate app → save project → subscribe to Pro → manage projects
```

## What changes

1. **PocketBase in `backend/`** — single binary, `docker-compose.yml`, `users`
   and `projects` collections, email+password auth.
2. **Flutter repository layer** — `AuthRepository` and `ProjectRepository`
   wrapping the PocketBase Dart SDK. No backend logic in widgets.
3. **Stripe webhook** — one serverless function (Vercel/Cloudflare) that
   receives `checkout.session.completed` and PATCHes the user's `is_pro` flag
   via PocketBase REST API.
4. **Builder integration** — the builder screen gains "Save" and "My Projects"
   from the repository layer. No new UI chrome — just the existing prompt rail
   + a save action.

## Affected files

- `backend/docker-compose.yml` — PocketBase service definition
- `backend/pb_migrations/` — collection schema (users, projects)
- `lib/src/cloud/pocketbase_client.dart` — PocketBase SDK singleton
- `lib/src/cloud/auth_repository.dart` — sign in, sign out, current user
- `lib/src/cloud/project_repository.dart` — save, load, list projects
- `lib/src/builder/builder_screen.dart` — wire save + load actions
- `api/stripe-webhook.js` — Stripe → PocketBase REST API (replaces the old
  no-op webhook)
- `test/cloud/auth_repository_test.dart` — auth tests with mock PocketBase
- `test/cloud/project_repository_test.dart` — project CRUD tests
