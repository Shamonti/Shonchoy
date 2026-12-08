# Google backup setup (one time)

Shonchoy backs up to a **hidden app folder in the user's Google Drive** (`appDataFolder`), signed in
with her Gmail account. She never sees the file, can't delete it by accident, and it is restored
automatically after a reinstall or on a new phone.

The only scope requested is `https://www.googleapis.com/auth/drive.appdata`. It is a
non-sensitive scope, so Google does not need to verify the app.

## 1. Google Cloud project
1. Open https://console.cloud.google.com/, create a project (e.g. `shonchoy`).
2. **APIs & Services → Library → Google Drive API → Enable.**
3. **APIs & Services → OAuth consent screen** (Google Auth Platform → Branding / Audience):
   - App name `Shonchoy`, your support email, user type **External**.
   - Data access / scopes: add `.../auth/drive.appdata`.
   - Audience: press **Publish app** so it is **In production**. In "Testing" mode, sign-in
     expires every 7 days. Production with only non-sensitive scopes needs no review.

## 2. OAuth clients
Create **both** under **APIs & Services → Credentials → Create credentials → OAuth client ID**:

| Type | Fields |
|---|---|
| **Android** | Package name `com.shonchoy.app`, SHA-1 of your signing key (below). Make one per key (debug and release). |
| **Web application** | No fields needed. Copy its **Client ID**; the app passes it as `serverClientId`, which Android sign-in requires. |

Get the SHA-1 fingerprints:
```sh
# debug key (used by `flutter run`)
keytool -list -v -alias androiddebugkey -keypass android -storepass android -keystore %USERPROFILE%\.android\debug.keystore
# release key (see README "Release build")
keytool -list -v -alias shonchoy -keystore android\app\shonchoy-release.jks
```

## 3. Build with the Web client ID
```sh
flutter run   --dart-define=GOOGLE_SERVER_CLIENT_ID=1234-abc.apps.googleusercontent.com
flutter build apk --release --dart-define=GOOGLE_SERVER_CLIENT_ID=1234-abc.apps.googleusercontent.com
```

## Troubleshooting
| Symptom | Cause |
|---|---|
| Sign-in closes immediately or fails with `DEVELOPER_ERROR` / code 10 | The SHA-1 or package name doesn't match an Android OAuth client. The release APK needs the **release** SHA-1. |
| Sign-in works, but the backup fails with 403 | The Drive API is not enabled, or the `drive.appdata` scope is missing from the consent screen. |
| Asked to sign in again every week | The consent screen is still in "Testing"; publish it. |
| Red "Could not connect" under the sign-in button | No internet, the app was built without `--dart-define=GOOGLE_SERVER_CLIENT_ID` (logged at launch), or the SHA-1 mismatch above. |
| "Not backed up" stays red after connecting | The phone is waiting for its first check of the Google backup (offline at launch), or Drive permission was removed. Tap **Back up now**: it retries and shows the consent screen again if needed. |
