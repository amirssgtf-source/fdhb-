# Binary Media Converter

Flutter starter app for Windows and Android. It converts small image/video files into a reversible UTF-8 text file containing literal bits (0 and 1), then restores the original bytes and filename on another device.

## Supported inputs
- Images: JPG, JPEG, PNG, WEBP, GIF, BMP
- Videos: MP4, MOV, MKV, AVI, WEBM, M4V

## Run locally
1. Install Flutter stable and the platform toolchains.
2. Run `flutter pub get`.
3. Run `flutter run -d windows` or `flutter run -d <android-device-id>`.

## Build
- Windows: `flutter build windows --release`
- Android APK: `flutter build apk --release`

GitHub Actions builds both targets on pushes and pull requests. Download generated builds from the Actions run artifacts.

## File format
The `.bits` text format starts with a `BMC01` header, stores the original filename (Base64URL) and byte length, then stores every source byte as exactly eight ASCII 0/1 characters. The decoder validates the bit count before reconstructing the original bytes.

## Current MVP limit
The UI caps input at 8 MiB because literal text bits use roughly eight times the original storage and the current implementation holds the encoded text in memory. Large-video streaming is a planned improvement. The app does not upload media to a server.
