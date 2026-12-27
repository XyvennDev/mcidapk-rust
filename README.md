<div align="center">
  <img src="assets/images/logo.png" alt="Mcid Hub Logo" width="108" height="108" />

  <h1>Mcid Hub — Android App</h1>

  <p>
    <strong>Hub Download Addon, Map, Texture Pack, Skin &amp; Aplikasi Minecraft Indonesia</strong><br/>
    Cepat, ringan, modern, dan terhubung langsung ke <a href="https://hub.mcid.web.id">hub.mcid.web.id</a>.
  </p>

  <p>
    <a href="https://github.com/XyvennDev/mcidapk-rust/releases/latest">
      <img src="https://img.shields.io/github/v/release/XyvennDev/mcidapk-rust?style=for-the-badge&color=0f9f93&label=RELEASE" alt="Latest Release" />
    </a>
    <a href="https://github.com/XyvennDev/mcidapk-rust/releases">
      <img src="https://img.shields.io/github/downloads/XyvennDev/mcidapk-rust/total?style=for-the-badge&color=0b6f67&label=DOWNLOADS" alt="Total Downloads" />
    </a>
    <a href="./LICENSE">
      <img src="https://img.shields.io/badge/LICENSE-All%20Rights%20Reserved-ef4444?style=for-the-badge" alt="All Rights Reserved" />
    </a>
    <img src="https://img.shields.io/badge/ANDROID-6.0%2B-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android 6.0+" />
  </p>

  <p>
    <a href="https://hub.mcid.web.id/download"><b>📥 Download APK Terbaru</b></a>
    &nbsp;•&nbsp;
    <a href="https://hub.mcid.web.id"><b>🌐 Kunjungi Website</b></a>
    &nbsp;•&nbsp;
    <a href="https://github.com/XyvennDev/mcidapk-rust/issues"><b>🐛 Laporkan Bug</b></a>
  </p>
</div>

---

## ✨ Fitur Utama

| Fitur | Keterangan |
| :--- | :--- |
| 🚀 **Cepat & Ringan** | Dibangun dengan antarmuka modern **Material 3** dan inti **Rust Native Core** untuk validasi keamanan URL & performa optimal. |
| 📦 **Katalog Lengkap** | Akses ribuan **Addon**, **Map**, **Texture Pack**, **Skin**, **Aplikasi**, dan **Link** Minecraft langsung dari HP. |
| 🔄 **Update Otomatis** | Notifikasi popup otomatis saat rilis baru tersedia lengkap dengan changelog, checksum SHA-256, dan nama file berversi (`mcidhub-v<versi>.apk`). |
| 💬 **Komunitas & Request** | Obrolan real-time dengan badge role (`Admin`, `Co-Admin`, `Moderator`, `Creator`) serta fitur buat & upvote request resource. |
| ⭐ **Detail, Rating & Bookmark** | Galeri screenshot, info kompatibilitas & versi, changelog, bookmark tersimpan, laporkan link rusak, serta ulasan & rating. |
| 🌗 **Tema Fleksibel** | Mendukung mode **Sistem**, **Terang**, dan **Gelap** dengan loading skeleton halus. |
| 🔐 **Aman & Terverifikasi** | Penyimpanan sesi terenkripsi (`flutter_secure_storage`), tanda tangan rilis resmi tetap, dan verifikasi integritas APK. |

## 📥 Cara Instalasi

1. Buka halaman [**Download Resmi Mcid Hub**](https://hub.mcid.web.id/download) atau tab [**Releases**](https://github.com/XyvennDev/mcidapk-rust/releases/latest).
2. Unduh file terbaru berformat **`mcidhub-v<versi>.apk`** (contoh: `mcidhub-v1.0.6.apk`).
3. Buka file APK lalu izinkan instalasi dari sumber ini jika diminta Android.
4. Mulai versi **`v1.0.5`**, semua pembaruan berikutnya dapat langsung dipasang menimpa versi lama tanpa perlu menghapus aplikasi.

> **Kebutuhan Minimal:** Android **6.0+** (API 23).

## 🏗️ Struktur Proyek

```text
mcidapk-rust/
├── .github/workflows/   # Build & rilis otomatis APK (GitHub Actions)
├── android/             # Konfigurasi Android native & signing rilis
├── assets/images/       # Logo & aset visual aplikasi
├── lib/                 # Kode sumber utama Flutter (Dart)
│   ├── core/            # Konfigurasi, tema, Rust FFI bridge, secure store
│   ├── models/          # Model data item, user, chat, request, rilis
│   ├── screens/         # Layar utama (Home, Jelajah, Komunitas, Profil, Pengaturan, Tentang)
│   ├── services/        # API client & auto-updater
│   ├── state/           # State management (Riverpod)
│   └── widgets/         # Komponen UI modern (SmartImage, AuthSheet, Skeleton, dll.)
└── rust/                # Library native Rust (libmcid_core.so)
```

## 🛠️ Build Lokal (Developer)

Prasyarat: **Flutter 3.50+**, **Java 17**, **Rust (`cargo-ndk`)**, dan **Android SDK**.

```bash
flutter pub get
flutter analyze
flutter build apk --release
```

## 🔒 Keamanan & Laporan Bug

Menemukan bug, error UI, atau celah keamanan?
- Laporkan bug umum lewat [**Issues**](https://github.com/XyvennDev/mcidapk-rust/issues).
- Untuk masalah keamanan, baca panduan di [**SECURITY.md**](./SECURITY.md).

## 📄 Lisensi & Hak Cipta

© 2026 **Mcid Hub (XyvennDev)** — **All Rights Reserved**.  
Kode sumber ini dipublikasikan hanya untuk transparansi dan peninjauan keamanan (bukan lisensi open-source). Dilarang memodifikasi, membangun ulang, mendistribusikan ulang, atau menggunakan nama/logo **Mcid Hub** tanpa izin tertulis. Lihat detail lengkap di [**LICENSE**](./LICENSE).

<div align="center">
  <br/>
  <sub>© 2026 <strong>Mcid Hub</strong>. All rights reserved.</sub>
</div>
