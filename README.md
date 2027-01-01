# GTF Downloader

GTF Downloader is an Android-first Flutter download manager with a Persian interface, a dark/blue default theme, a light theme, direct HTTP/HTTPS downloads, progress display, cancellation, a local downloads list, session byte statistics, and lossless GZIP compression/extraction.

## Current features
- Android app, designed for Android 8.0 (API 26) and newer.
- Direct single-file HTTP/HTTPS downloads with progress and cancellation.
- Private app storage in the GTF Downloads folder.
- Duplicate filename protection.
- GZIP compression and extraction without data loss.
- Persian interface and light/dark themes.

## Important limitations
- GZIP is lossless but does not guarantee smaller output, especially for MP4, ZIP, APK, and other already-compressed formats.
- Compression after downloading does not reduce internet usage. Real network savings require the source server to provide a smaller representation before download.
- Wi-Fi-only is currently a manual lock; automatic network-type detection is not yet implemented.
- Downloads are single-stream. HTTP Range resume, ETag validation, segmented downloads, scheduling, and foreground-service notifications are planned.
- Statistics show bytes received by the app during the current session, not carrier-billed usage.
- Dedicated image/video transcoding is not included in this first version.

## Build
```bash
flutter pub get
dart run flutter_launcher_icons
flutter test
flutter build apk --release
```

APK output: `build/app/outputs/flutter-apk/app-release.apk`.
