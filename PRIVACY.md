# Frame — Privacy Policy

**Last updated:** 26 December 2026
**App:** Frame (personal offline video player), version 1.0.0+1

## Short version

Frame does not collect, send, sell, or share anything about you. It has no internet access at all. Everything you do in the app stays on your device.

## What the app stores on your device

- **Your videos' index:** file names, content URIs, durations, sizes, resolutions and the date you added them (SQLite database `frame.sqlite`).
- **Your activity:** playback history, resume positions, favourites, playlists, bookmarks and learning notes.
- **Your settings:** theme, language, playback speed, subtitle size, gesture preferences, privacy toggles, thumbnail cache limit, app-lock preferences.
- **Thumbnails:** small JPEG images generated from your videos, kept in the app cache (default limit 200 MB, changeable in Settings).
- **App-lock data:** the timestamp of your last successful unlock, stored in Android Keystore-backed encrypted storage.

## What the app does NOT do

- **No internet.** The app declares no `INTERNET` permission and makes no network requests of any kind.
- **No accounts.** There is no sign-in, no profile, no cloud account.
- **No ads, no analytics, no trackers.** No advertising or analytics SDK is included (no Firebase, no crash reporting, no usage statistics).
- **No location, contacts, camera, microphone, SMS, or advertising ID.** None of these permissions are requested or used.
- **No background scanning.** The app only sees files and folders you explicitly pick through the system file picker (Storage Access Framework). It never scans your storage on its own.
- **No file deletion.** Removing a video from the library removes only its index entry. Your files are never deleted, moved, or modified by the app.
- **No sensitive logging.** Errors are shown as friendly messages. No file paths, no stack traces, no personal data is written to any log that leaves the device.

## Permissions the app uses (and why)

| Permission | Why |
|---|---|
| `WAKE_LOCK` | Keeps the CPU awake during background playback only. |
| `FOREGROUND_SERVICE` / `FOREGROUND_SERVICE_MEDIA_PLAYBACK` | Runs playback in the background with a media notification. |
| `POST_NOTIFICATIONS` (Android 13+) | Shows the media notification while playing in the background. If you deny it, playback still works — only the notification is hidden. |

## Your controls

- **Clear history, search history, thumbnails, folders, or all app data** — Settings → Privacy & Security / Storage & Cache.
- **Turn off history or search-history collection** — Settings → Privacy & Security.
- **Revoke file access** — remove a folder in the Folders screen (this also releases its stored permission), or revoke it in Android Settings → Apps → Frame → Permissions.
- **App lock** — optional biometric or device-credential lock with auto-lock and screenshot protection (Settings → Privacy & Security).
- **Hidden folders are not encrypted.** Hiding a folder only hides it inside the app; it does not protect the files from other apps or from anyone with access to your device storage.

## Contact

Frame has no developer account, no support backend, and no way to receive data from you. Questions about this policy go to the person who gave you the app.
