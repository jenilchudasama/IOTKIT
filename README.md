# IOT KIT

Flutter shop app for Android and iOS. Backend: Supabase (Postgres, Auth, Storage, Realtime, one Edge Function). Payment: cash on delivery only.

- Customers: browse, search, cart, wishlist, place order (COD), see order progress, cancel before the store confirms.
- One admin account: products, categories, banners, orders (accept, pack, ship, deliver, cancel), store settings.
- Admin changes reach customer phones live (Supabase Realtime).

## Order flow

1. Customer places order. Status `placed`. Stock is reserved at once.
2. Customer may cancel while `placed`. Stock goes back.
3. Admin taps **Accept**. Status `confirmed`. Customer sees the tick.
4. Admin moves it to `packed`, `shipped`, `delivered`. Customer sees each tick.
5. Admin may cancel any order before `delivered`. Stock goes back.

Customers cannot change status directly. Database rules enforce this.

## 1. Placeholders you fill in

| # | Where | Placeholder | Where to get it |
|---|---|---|---|
| 1 | `env.json` | `SUPABASE_URL` | Supabase > Project Settings > API > Project URL |
| 2 | `env.json` | `SUPABASE_ANON_KEY` | Supabase > Project Settings > API > anon public key |
| 3 | `env.json` | `SENTRY_DSN` (optional, empty = off) | sentry.io |
| 4 | `supabase/seed/set_admin.sql` | `REPLACE_WITH_ADMIN_GMAIL` | Gmail you sign in with as admin |
| 5 | Supabase Auth > URL Configuration | Redirect URL `com.iotkit.app://login-callback/` | Add it |
| 6 | Supabase Auth > Providers > Google | Client ID and secret | Google Cloud Console, OAuth client (Web). Redirect URI: `https://YOUR-PROJECT.supabase.co/auth/v1/callback` |
| 7 | GitHub secrets (optional) | `SUPABASE_URL`, `SUPABASE_ANON_KEY` | Keep-alive workflow |
| 8 | `android/key.properties` (create) | Release keystore | `keytool`. Keep file and password safe |
| 9 | Xcode | Development Team | Apple Developer account ($99/year) |

Store name, support email and phone, shipping fee, free-shipping limit and announcement are entered in the admin area of the app.

## 2. One-time setup, in order

1. Create a Supabase project (free plan allows 2 active; use one for staging, one for production).
2. Fill `env.json` (items 1 to 3).
3. Install the Supabase CLI and link:
   ```
   supabase link --project-ref YOUR-PROJECT-REF
   supabase db push
   supabase functions deploy delete-account
   ```
4. Authentication > URL Configuration: add the redirect (item 5).
5. Authentication > Providers > Google: enable and paste item 6.
6. Open the app once and sign in with the admin Gmail. This creates the profile row.
7. Run `supabase/seed/set_admin.sql` (item 4) in the SQL editor. Check one admin row exists.
8. On staging only: `supabase db query --linked -f supabase/tests/order_rules_test.sql`. Must print `ALL COD ORDER RULE CHECKS PASSED`.

## 3. Run the app

Android Studio needs the Android SDK installed for Android builds. Windows works without it.

```
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d windows --dart-define-from-file=env.json     # Windows desktop
flutter run -d <android-device-id> --dart-define-from-file=env.json
flutter test
```

Web is not a target: the local cache uses native SQLite, which does not run in browsers.

If `env.json` still has placeholders, the app shows a "Setup required" screen listing the missing keys.

## 4. Release builds

```
flutter build appbundle --dart-define-from-file=env.json   # Google Play
flutter build ipa --dart-define-from-file=env.json         # App Store (Mac + Xcode)
```

Release still uses debug signing in `android/app/build.gradle.kts`. Change it to your keystore (item 8) before upload.

## 5. Security model

- Prices, GST, shipping, stock and totals are computed in `compute_order()` in the database. The app sends only product ids and quantities.
- `place_order()` and `cancel_order()` are the only write paths for orders. Both run as the database owner and check the caller.
- Admin is `profiles.role = 'admin'`, enforced by Row Level Security on every table and in storage. Customers cannot change their own role or any order status.
- A status trigger blocks reopening cancelled orders and changing delivered orders.
- Account deletion keeps order records with the user link cleared.

## 6. Not built yet

- Saved address book (checkout asks each time).
- Push notifications (status updates appear inside the app only).
- Separate thumbnail sizes (images stored up to 1200 px WebP).
- Privacy policy screen and store listing text (both stores need a public privacy policy URL).
- Full catalog is loaded at once (fine for a few hundred products).
- Not yet run on a real phone or against a live Supabase project.

## 7. Layout

```
lib/
  app/                 router, session (sign-in and role), app shell
  core/                env, theme, glass panels, motion, logging
  data/                models, Drift cache, repositories (catalog, cart, orders, account, admin)
  features/            auth, shop, cart, checkout, orders, profile, admin, setup
supabase/
  migrations/          schema, RLS, COD order functions, storage buckets
  functions/           delete-account (Edge Function)
  seed/set_admin.sql   owner step: make your account admin
  tests/               order and RLS checks (staging only)
.github/workflows/     keep-alive ping for the free Supabase plan
```
