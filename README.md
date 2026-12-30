# dscan

A Flutter document scanning app for Android and iOS. Scan documents with the camera or import images from the gallery, organize them into folders, and export them as PDF files.

## Features

### Scanning
- **Camera scan** — Uses the native document scanner (ML Kit Document Scanner on Android, VisionKit on iOS) with automatic edge detection and crop.
- **Auto-capture** — Optional setting that enables faster single-page automatic capture.
- **Gallery scan** — Select one or more images from the device gallery.
- **Customize Scan** — Before processing gallery images, adjust the scan area by dragging four corner handles and rotate images left or right.
- **OCR text from image** — Extract text from a gallery image with on-device ML Kit text recognition, then copy or share the text. OCR results are temporary and are not saved to the document database.
- **Share / Open with** — Share or open images from other apps into Dscan. The shared-image screen offers two tools: **Scan Document** (customize and save as a new document) and **OCR Text from Image** (extract text without saving).
- **Scan quality** — Choose between Low (72 DPI), Medium (150 DPI), and High (300 DPI). Images are resized and compressed in the background.
- **Child pages** — Use **Scan Again** from a document folder to add more pages to the same document without creating a new folder.
- **Loading feedback** — An animated loading dialog is shown while scanned pages are processed and saved, then fades out before the document page appears.

### Document Management
- **Home screen** — Quick access to camera/gallery scanning and the latest document folder.
- **Recent Folders** — Browse all document folders and search by name.
- **Document Folder** — View scanned pages in a grid, select multiple pages, rename or delete documents, delete selected pages, and renumber remaining pages automatically.
- **PDF export** — Export all pages of a document as a single PDF, or share only the selected pages as a PDF.
- **Success feedback** — Scan completion is shown with a SnackBar containing a **Scan again** action.

### Settings
- **Auto-capture** — Toggle automatic single-picture capture behavior.
- **Scan quality** — Select Low, Medium, or High output quality.
- **Notifications** — Disabled by default. Enabling it requests system notification permission and shows a system notification when PDF export finishes.
- **Theme** — Light and dark themes with blue accents. Dark mode uses a black background with gray surfaces.

## Tech Stack
- Flutter / Dart
- Riverpod for state management
- Hive for local persistence
- `flutter_doc_scanner` for camera document scanning
- `image_picker` for gallery import
- `image` for image rotation, perspective cropping, resizing, and compression
- `google_mlkit_text_recognition` for on-device OCR
- `pdf` and `share_plus` for PDF generation and sharing
- `flutter_local_notifications` for export completion notifications

## Getting Started

```bash
flutter pub get
flutter run
```

Build a release APK:

```bash
flutter build apk --release
```

Check for static analysis issues:

```bash
flutter analyze
```

## Platform Setup

### Android
- Minimum SDK: 21
- Camera permission is handled by the document scanner plugin.
- Notification permission (`POST_NOTIFICATIONS`) is requested only when notifications are enabled in Settings.
- Release builds use R8 resource shrinking. Required keep rules are configured in:
  - `android/app/proguard-rules.pro`
  - `android/app/src/main/res/raw/keep.xml`

### iOS
- Minimum iOS version: 13.0
- Camera usage description is required in `ios/Runner/Info.plist` for camera scanning.
- Notification permissions are requested when notifications are enabled in Settings.

## Project Structure

```text
lib/
  config/       App constants and logging
  flow/         Scan, share, and PDF export flows
  model/        Data models and theme/scan settings
  nav/          Bottom navigation shell
  riverpod/     Riverpod providers and state notifiers
  route/        Named app routes
  screen/       Home, Recent, Settings, Detail, and Gallery Customize screens
  service/      Database, settings, notifications, image quality, and PDF services
  theme/        Light and dark themes
  widget/       Reusable UI components
```
