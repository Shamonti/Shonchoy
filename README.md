# Shonchoy (সঞ্চয়)

A very simple Android money app for a retired household manager. It tracks pension, rent and
savings income and the household's spending. Bangla first, with an English toggle. Data is saved on
the phone and backed up to the user's Google account, so it survives an uninstall or a new phone.

## What it does
| Screen | Purpose |
|---|---|
| **Home** | This month's income, spending and what's left. Two big buttons: **টাকা এলো** (money in) and **টাকা গেলো** (money out). Rent paid/due per tenant and the next savings maturity. |
| **History (হিসাব)** | Month by month, grouped by day. Tap an entry to edit or delete it. |
| **Rent (ভাড়া)** | Tenants and their monthly rent. **ভাড়া পেয়েছি** (rent received) records the income in one tap. |
| **Savings (সঞ্চয়)** | FDRs and Sanchayapatra, with amount, rate and maturity date (red when it's 30 days away or less). |
| **Settings** | Language, Google connection, last backup time, Back up now, Restore. |

Design notes for a 60+ user:
- Text is 18sp or larger, and amounts are up to 40sp.
- Every button has a text label and is at least 56dp tall.
- There are no swipes or long-presses.
- Every delete asks for confirmation.
- Income and expense are shown with **+/−** as well as green/red.

## How data is kept
- **On the phone:** SQLite (`lib/data/db.dart`). Money is stored as integer **poisha**.
- **On Google:** `shonchoy_backup.json` in the hidden Drive app folder (`lib/data/backup.dart`).
  - **When it's uploaded:** 5 seconds after any change, when the app goes to the background, and from "Back up now".
  - **When it's restored:**
    - Automatically, when the phone has no data and a backup exists (a reinstall or new phone).
    - Manually from Settings, which asks for confirmation first.
  - **Safety:** a restore runs in a single transaction and is checked first, so a bad backup never wipes the phone's data.
  - **When there's no internet:** the app keeps working. Settings shows "Not backed up" in red, and the upload retries on the next change.
- There are no background jobs; the app only changes when she uses it.

## Code map
```
lib/main.dart          app, bottom navigation, first-launch "connect Google" page
lib/ui.dart            theme (Dokterian-style blue/white cards) + shared widgets
lib/l10n.dart          Bangla/English strings, ৳ formatting, Bangla digit input
lib/state.dart         app-wide repo + backup instances
lib/data/db.dart       schema + fixed categories
lib/data/repo.dart     every SQL query, export/import for backup
lib/data/backup.dart   Google sign-in + Drive upload/download
lib/screens/           home, add_entry, history, rent, savings, settings
test/                  unit + widget tests (in-memory SQLite)
```

## Develop
You need Flutter (stable), the Android SDK and JDK 17.
```sh
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client id>
```
Set up Google sign-in first: see [docs/GOOGLE_SETUP.md](docs/GOOGLE_SETUP.md). Without it, the app
works fully offline, but backup fails.

## Release build and installing on her phone
1. Create a signing key once and keep it safe (losing it means you can't update the installed app):
   `keytool -genkey -v -keystore android/app/shonchoy-release.jks -alias shonchoy -keyalg RSA -keysize 2048 -validity 10000`
2. Add the key's SHA-1 as an Android OAuth client (see docs/GOOGLE_SETUP.md).
3. Create `android/key.properties` (git-ignored):
   ```
   storePassword=...
   keyPassword=...
   keyAlias=shonchoy
   storeFile=shonchoy-release.jks
   ```
4. `flutter build apk --release --dart-define=GOOGLE_SERVER_CLIENT_ID=<web client id>`
5. Copy `build/app/outputs/flutter-apk/app-release.apk` to her phone, open it and allow
   "Install unknown apps".
6. On first launch, tap **গুগল দিয়ে যুক্ত করুন** (Connect with Google) and pick her Gmail.

## Before handing it over
- [ ] Sign in, add 3 entries, and check that Settings shows a backup time.
- [ ] Uninstall, reinstall and sign in. All the data should come back.
- [ ] Turn on airplane mode, add an entry, and check it shows "Not backed up". Turn the internet back on, add or edit something, and check the backup succeeds.
- [ ] Switch the language and check every screen.
- [ ] Watch her add the pension entry without help.

## Not in v1 (on purpose)
Budgets, charts, recurring entries, notifications, PIN lock, CSV export and iOS. Each can be added
without changing the schema.
