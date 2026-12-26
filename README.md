# Binary Media Converter

Flutter app for Windows and Android. It converts image/video bytes into a reversible text file containing literal 0/1 characters and restores those bytes on another device.

## Supported inputs
- Images: JPG, JPEG, PNG, WEBP, GIF, BMP
- Videos: MP4, MOV, MKV, AVI, WEBM, M4V

## Streaming version
Version 1.1 reads the source in a stream and writes the bit text incrementally to a temporary file. It removes the previous 8 MiB application limit and avoids keeping the entire expanded bit string in RAM. On Windows, the user selects a destination path. On Android, the generated file is handed to the Android share sheet so it can be saved or transferred using an installed destination app.

The literal text representation is approximately 8 times the source file size, plus a small header. Make sure the destination has enough free space. Very large files will take longer to convert and transfer.

## Run locally
1. Install Flutter stable and the platform toolchains.
2. Run `flutter pub get`.
3. Run `flutter run -d windows` or `flutter run -d <android-device-id>`.

## Build
- Windows: `flutter build windows --release`
- Android APK: `flutter build apk --release`

GitHub Actions builds both targets on pushes and pull requests. Download generated builds from the Actions run artifacts.

## File format
The `.bits` text format starts with `BMC02`, stores the original filename as Base64URL and the original byte length, then stores exactly eight ASCII 0/1 characters for every original byte. The decoder validates the header, byte alignment, and expected size before reconstructing the file.

## Privacy
Media is processed locally. The app does not upload source media to a server.
