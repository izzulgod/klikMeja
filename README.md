# KlikMeja

KlikMeja is a Flutter app for restaurant owners and staff. Without Supabase
compile-time values it opens in offline demo mode with local dummy data.

## Run

```sh
flutter pub get
```

## Supabase setup

The app stays in demo mode when Supabase compile-time values are not provided.
For live restaurant operations:

1. The owner-onboarding migration is already applied in this project. If not
   already applied, run `supabase/migrations/20261228163000_restaurant_operations.sql`
   once in the Supabase SQL Editor, then run
   `supabase/migrations/20261228170000_demo_restaurant_data.sql` once. Do not
   rerun migrations that have already been applied.
2. Save the project URL and its publishable key (or legacy anon key) in
   `.env.local.json` (this local file is ignored by Git):

   ```sh
   {
     "SUPABASE_URL": "https://YOUR_PROJECT.supabase.co",
     "SUPABASE_PUBLISHABLE_KEY": "YOUR_PUBLISHABLE_KEY"
   }
   ```

3. Run Flutter with the local Supabase config. On the Android emulator:

   ```sh
   flutter run -d emulator-5554 --dart-define-from-file=.env.local.json
   ```

   Or in Chrome:

   ```sh
   flutter run -d chrome --web-port=3000 --dart-define-from-file=.env.local.json
   ```

4. In Supabase **Authentication → URL Configuration**, set the Site URL to the
   app's actual web origin and add each development/deployed origin to the
   Redirect URLs allowlist (for example `http://localhost:3000/**` for a local
   web run on port 3000). Confirmation links redirect to the web origin that
   initiated signup; users can then return to the app and sign in.

The app uses only the publishable client key. Never put a service-role or secret
key in Flutter. The migration applies tenant-scoped RLS, employee roles,
restaurant media storage, and order/report RPCs. Employee invites are stored
inside the restaurant but are not emailed by this client: share the invitee
email and ask them to sign up with that same verified address. QR codes contain
a stable table token, but the customer ordering route
`https://klikmeja.app/order/{restaurantSlug}?table={tableToken}` is a future
frontend route and does not accept orders yet. Customer reviews are not
implemented.

### KlikMeja AI

The Owner AI screen uses a Supabase Edge Function and OpenRouter. It sends
aggregated sales, order-count, and top-item report data for the last 30 days;
it does not send customer names or order details. It uses OpenRouter's
`openrouter/free` router, which selects an available free model for each request.
The specific model can vary, and free-model availability and rate limits are
controlled by OpenRouter and its upstream providers.
The AI screen renders responses as Markdown, keeps up to 50 conversation turns
per signed-in user and restaurant in local app storage, and shows a compact
daily quota pill when the provider exposes it. Provider and model names are not
shown in the app UI. The Edge Function reserves output budget for reasoning
tokens, limits reasoning effort, and retries with a larger budget so a reasoning
model cannot consume the whole `max_tokens` limit before writing an answer.

1. In Supabase Dashboard, open **Edge Functions → Secrets** and add
   `OPENROUTER_API_KEY` with your OpenRouter key as its value.
2. From the repository root, authenticate the Supabase CLI and deploy:

   ```sh
   npx supabase login
   npx supabase link --project-ref YOUR_PROJECT_REF
   npx supabase functions deploy restaurant-ai
   ```

The OpenRouter key must remain a Supabase secret. Never put it in Flutter,
`.env.local.json`, or Git. Free-model requests still share the account's
OpenRouter quota.

An Owner can use **Isi data demo** on the home screen to add missing sample
menu items with bundled photos, tables, orders, and non-delivering employee
invitations. Existing menu items and tables are reused; the sample orders are
added to reports. The action is hidden once restaurant data is present or the
demo seed has already been recorded.

## Demo

Choose **Owner** or **Karyawan** on the login screen, then tap **Masuk**. The
email and password fields are prefilled for the selected role; any valid email
and password with at least six characters can continue.

## Included flows

- Restaurant-scoped order queue, order details, and status flow (live mode)
- Menu editing, availability, photo upload, and archive (live mode)
- Restaurant-scoped menu categories and best-selling item reports
- Employee invitation records, roles, details, deactivation, and access removal
- Restaurant tables with stable QR display/copy
- Persisted sales and best-selling item reports
- Local demo flows remain available without Supabase configuration

The app's source is organized under `lib/models`, `lib/state`, `lib/theme`,
`lib/widgets`, `lib/screens`, and `lib/routing`. Restaurant photography is
bundled in `assets/images`.
