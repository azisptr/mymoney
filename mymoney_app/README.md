# MYMONEY (Flutter)

Flutter + Riverpod, arsitektur feature-first. Tema gelap fintech.

## Setup pertama kali

Folder platform (`android/`, `ios/`) belum dibuat. Jalankan di folder ini:

```bash
flutter create . --org com.mymoney --project-name mymoney_app
flutter pub get
flutter analyze
```

Perintah `flutter create .` tidak menimpa `lib/` dan `pubspec.yaml`.

## Konfigurasi platform

**Android** (`android/app/src/main/AndroidManifest.xml`):
- `<uses-permission android:name="android.permission.INTERNET"/>`
- Untuk backend HTTP lokal: `android:usesCleartextTraffic="true"` pada `<application>` (hanya dev).
- Agar tombol WhatsApp terbuka, dalam `<manifest>`:
  ```xml
  <queries>
    <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>
  </queries>
  ```

**iOS** (`ios/Runner/Info.plist`):
- `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription` (scan struk)
- `LSApplicationQueriesSchemes` berisi `whatsapp` dan `https`

## Menjalankan

```bash
# Emulator Android (default http://10.0.2.2:3000/api/v1)
flutter run
# Perangkat fisik / server lain
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api/v1
```

## Struktur

`lib/core` (tema, jaringan Dio + auto-refresh JWT, util, widget bersama) dan
`lib/features/<fitur>/{data,presentation}`: auth, wallets, categories, transactions,
dashboard, budgets, goals, bills, debts, intelligence, shell.
