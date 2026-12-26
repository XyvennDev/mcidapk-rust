# Mcid Hub Mobile (`mcidhub-mobile`)

Aplikasi Android native untuk **Mcid Hub** (`https://hub.mcid.web.id`) yang dibangun dengan **Flutter 3.50 (Dart 3.14)**, **`material_ui`**, dan **Rust Core (`libmcid_core.so`)**.

## Fitur Utama
- **UI Native Material 3 Expressive**: Floating pill bottom nav (Beranda, Jelajah, Komunitas, Profil), Spotlight carousel, collapsing hero banner, pull-to-refresh, dan shimmer loading.
- **Rust Native Core (`rust/src/lib.rs`)**:
  - Verifikasi streaming **SHA-256** untuk file update APK.
  - Pencarian, filter kategori, dan ranking katalog cepat.
  - Validasi & sanitasi URL eksternal (blok skema berbahaya, hanya `https://`/`http://`).
- **Auto Check & In-App Update**: Cek `GitHub Releases API` (`XyvennDev/addonmcid/releases/latest`), download `mcidhub-latest.apk` dengan progress bar, verifikasi SHA-256 lewat Rust, lalu langsung buka Android Package Installer via `MethodChannel` + `FileProvider`.
- **Tema Gelap / Terang / Ikuti Sistem**: Tersimpan aman di perangkat.
- **Keamanan**: `flutter_secure_storage` v11 (RSA OAEP + AES-GCM), `allowBackup="false"`, `usesCleartextTraffic="false"`, R8 minify & shrink resources.

## Cara Build
Push ke repository GitHub yang memiliki GitHub Actions — workflow `.github/workflows/build-apk.yml` (Node 24) akan otomatis:
1. Menjalankan `cargo test` pada Rust Core.
2. Mengompilasi `libmcid_core.so` (`arm64-v8a` & `armeabi-v7a`) dengan `cargo-ndk`.
3. Membangun `mcidhub-latest.apk` dan menghasilkan checksum `mcidhub-latest.apk.sha256`.
4. Merilis ke GitHub Releases (1 file APK tetap: `mcidhub-latest.apk`).

Build lokal:
```bash
cd rust
cargo ndk -t arm64-v8a -t armeabi-v7a -o ../android/app/src/main/jniLibs build --release
cd ..
flutter pub get
flutter analyze
flutter build apk --release --dart-define=APP_URL=https://hub.mcid.web.id
```
