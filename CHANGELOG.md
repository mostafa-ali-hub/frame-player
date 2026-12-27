# Changelog

## 1.0.0+1 — 2026-12-26

- Initial release of Frame, a personal offline Android video player.
- Feature-first Clean Architecture (Flutter + Dart, Riverpod, go_router,
  Drift + SQLite, Kotlin + Media3 ExoPlayer).
- Screens: Home, Video Library, Folders, Search, Playlists, Video Player
  (landscape + portrait), Bookmarks & Learning Mode, Settings.
- Playback: single native Media3 ExoPlayer instance, MediaSession,
  audio focus, Picture in Picture, background/foreground lifecycle,
  process-death recovery, Bluetooth/headphone handling, track selection,
  external subtitles (SRT/VTT/SSA/ASS).
- Privacy: no INTERNET permission, no accounts, no analytics, no ads,
  no trackers. Storage Access Framework only; all data stays on device.
- Accessibility: WCAG 2.2 AA targets, TalkBack labels, 48x48dp touch
  targets, dynamic text scaling, reduced motion, full RTL/LTR support.
- Arabic + English localization.
