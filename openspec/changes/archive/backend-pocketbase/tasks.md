# Tasks: backend-pocketbase

## 1. PocketBase setup

- [ ] 1.1 Create `backend/docker-compose.yml` with PocketBase service
- [ ] 1.2 Add `backend/pb_data/.gitignore` (ignore SQLite file)
- [ ] 1.3 Add `backend/.env.example` with Stripe + PocketBase admin vars
- [ ] 1.4 Create `users` collection migration (add `is_pro` bool field)
- [ ] 1.5 Create `projects` collection migration (user relation, name, irJson)

## 2. Flutter repository layer

- [ ] 2.1 Add `pocketbase` package to `pubspec.yaml`
- [ ] 2.2 Create `lib/src/cloud/pocketbase_client.dart` — SDK singleton, reads `POCKETBASE_URL` from `--dart-define`
- [ ] 2.3 Create `lib/src/cloud/auth_repository.dart` — sign in, sign up, sign out, current user
- [ ] 2.4 Create `lib/src/cloud/project_repository.dart` — save, list, get, update, delete
- [ ] 2.5 Create `lib/src/cloud/models.dart` — `Project` data class

## 3. Builder integration

- [ ] 3.1 Add "Save" button to builder preview toolbar (visible when signed in)
- [ ] 3.2 Add "My Projects" dialog accessible from nav sidebar
- [ ] 3.3 Wire save action to `ProjectRepository.saveProject()`
- [ ] 3.4 Wire project load to builder's `_loadApp()` method
- [ ] 3.5 Show sign-in prompt when signed-out user taps Save

## 4. Stripe integration

- [ ] 4.1 Create `api/create-checkout-session.js` — creates Stripe session with userId in metadata
- [ ] 4.2 Create `api/stripe-webhook.js` — verifies signature, PATCHes PocketBase user `is_pro=true`
- [ ] 4.3 Add "Go Pro" button to pricing section, wired to checkout session creation
- [ ] 4.4 Create `lib/src/cloud/stripe_checkout.dart` — client-side checkout launcher

## 5. Testing

- [ ] 5.1 Create `test/cloud/auth_repository_test.dart` — mock PocketBase, test sign in/out
- [ ] 5.2 Create `test/cloud/project_repository_test.dart` — mock PocketBase, test CRUD
- [ ] 5.3 Create `test/cloud/pocketbase_client_test.dart` — URL resolution from --dart-define

## 6. Dev experience

- [ ] 6.1 Add `README.md` section: "Running locally" with docker-compose instructions
- [ ] 6.2 Add `Makefile` with `dev` target (starts PocketBase + Flutter)
- [ ] 6.3 Verify: `flutter test` all green, `flutter analyze` 0 errors
- [ ] 6.4 Manual: sign in → generate → save → reload → load project
- [ ] 6.5 Manual: sign in → Pro checkout → webhook → is_pro=true
