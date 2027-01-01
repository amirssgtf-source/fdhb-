# GTF Downloader

GTF Downloader is an Android-first Flutter download manager with a Persian interface, dark/blue default theme, light theme, direct HTTP/HTTPS downloads, progress display, cancellation, local file management, session byte statistics, and lossless GZIP compression/extraction.

## Current features
- Android app, designed for Android 8.0 (API 26) and newer.
- Direct single-file HTTP/HTTPS downloads with progress and cancellation.
- Private app storage in the GTF Downloads folder.
- Duplicate filename protection.
- GZIP compression and extraction without data loss.
- Persian interface and light/dark themes.
- GTF launcher icon artwork in `assets/gtf_icon.svg`; the Android build workflow converts it to PNG and generates launcher icons.

## Important limitations
- GZIP is lossless but does not guarantee smaller output, especially for MP4, ZIP, APK, and other already-compressed formats.
- Compression after downloading does not reduce internet usage. Real network savings require the source server to provide a smaller representation before download.
- Wi-Fi-only is currently a manual lock; automatic network-type detection is not yet implemented.
- Downloads are single-stream. HTTP Range resume, ETag validation, segmented downloads, scheduling, and foreground-service notifications are planned.
- Statistics show bytes received by the app during the current session, not carrier-billed usage.
- Dedicated image/video transcoding is not included in this first version.

## Build
The GitHub Actions workflow builds a release APK automatically. For a local build:
```bash
python3 -m pip install cairosvg
python3 -c "import cairosvg; cairosvg.svg2png(url='assets/gtf_icon.svg', write_to='assets/gtf_icon.png', output_width=512, output_height=512)"
flutter pub get
dart run flutter_launcher_icons
flutter test
flutter build apk --release
```

APK output: `build/app/outputs/flutter-apk/app-release.apk`.
