# Valoric — Product Hunt Launch

## Taglines (≤60 chars each)

1. "Prompt to production Flutter. Open-source kernel."
2. "Natural language → typed IR → live app → exportable Flutter."
3. "Where invalid software is unrepresentable."

## Five-Shot Gallery

Each prompt regenerates its shot in-app via the mock generator (offline, no key). Open `/app/?prompt=…` or paste into the builder.

1. **Expense tracker** — "Expense tracker with categories and monthly totals"
2. **Analytics dashboard** — "An analytics dashboard with stat cards and a chart"
3. **Editorial reading list** — "An editorial reading list grid of book cards"
4. **Chat app** — "A chat app with a message list and input row"
5. **Settings page** — "A settings page with grouped sections and toggles"

## Maker First-Comment Draft

> We're [name] and [name], the makers of Valoric. We got tired of toy app generators that produce static screenshots. Valoric compiles natural language into a typed IR document through a closed-algebra kernel, renders it live, and exports a standard Flutter project you can `flutter run` anywhere.
>
> Three things make it different:
> - **The kernel is the spec.** Exhaustiveness *is* the compiler — a switch that forgets a case fails to compile.
> - **No vendor lock-in.** Your exported zip is a plain Flutter project. It phones home to no one.
> - **Honest states.** Empty lists show as empty. Errors show as errors. No fake data, no "lorem ipsum" dashboards.
>
> The default generator is an offline mock — you can build a full app with zero network and no API key. When you want live AI, toggle the Cerebras generator with your own key.
>
> Open-source, MIT-licensed. We'd love your feedback — what should we build next?

## Launch-Day Checklist

- **Timezone:** PT (Pacific Time) — launch at 12:01 AM PT.
- **Prep hour (T-60min):**
  - Verify `flutter analyze` + `flutter test` + `bash scripts/build-web.sh` all green.
  - Confirm landing page (`/`) and builder (`/app/`) load on staging.
  - Pre-write the maker first-comment (above) in a paste buffer.
  - Screenshot the five gallery shots for backup.
- **Reply cadence:** Monitor comments every 15 min for the first 4 hours, then hourly through the day. Reply to every thoughtful comment — silence reads as indifference.
- **Claims discipline:**
  - Never claim "AI-powered" without noting the offline mock default.
  - Never claim "one-click export" — it's generate → review → export.
  - Never use fake metrics ("42ms", "12MB", "WASM-V8", deploy numbers). If we haven't measured it, we don't say it.
  - Pricing must match `lib/src/builder/saas/plans.dart`: Free trial / Pro $29 / Business $79 / Managed custom.
- **EOD:** Post a "thank you" update with the day's top feature request.
