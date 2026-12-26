<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/icon/GerakKuy-lime.png">
    <source media="(prefers-color-scheme: light)" srcset="assets/icon/GerakKuy-gelap.png">
    <img src="assets/icon/GerakKuy-gelap.png" alt="GerakKuy Logo" width="120">
  </picture>

  <h1>GerakKuy</h1>

  <p>Aplikasi pelacak olahraga Flutter untuk <strong>Run</strong>, <strong>Gym</strong>, dan <strong>Hiking</strong> dengan peta OpenStreetMap, Route Share Studio, serta sinkronisasi Firebase offline-first.</p>

  <p>
    <a href="https://github.com/Wqworld/GerakKuy/releases/latest">
      <img src="https://img.shields.io/badge/Download%20APK-Latest%20Release-C6FF00?style=for-the-badge&logo=android&logoColor=0E1110" alt="Download APK">
    </a>
  </p>

  <p>
    <img src="https://img.shields.io/badge/Flutter-Android%20%7C%20iOS-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter">
    <img src="https://img.shields.io/badge/Dart-%5E3.13.7-0175C2?style=flat-square&logo=dart&logoColor=white" alt="Dart">
    <img src="https://img.shields.io/badge/Map-OpenStreetMap-7EBC6F?style=flat-square&logo=openstreetmap&logoColor=white" alt="OpenStreetMap">
    <img src="https://img.shields.io/badge/Backend-Firebase-FFCA28?style=flat-square&logo=firebase&logoColor=black" alt="Firebase">
  </p>
</div>

---

## Download

Unduh file APK Android versi terbaru dari halaman GitHub Releases:

- **[Download GerakKuy APK (Latest Release)](https://github.com/Wqworld/GerakKuy/releases/latest)**

Cara instal di Android:
1. Unduh file `app-release.apk` dari halaman rilis terbaru.
2. Buka file APK dan izinkan **Install from unknown sources** bila diminta.
3. Jalankan **GerakKuy** — bisa langsung dipakai dalam mode offline atau masuk dengan akun Google / Email untuk sinkronisasi cloud.

---

## Fitur Utama

### Run & Hiking (OpenStreetMap GPS)
- **Live GPS Tracking** dengan peta OpenStreetMap mode gelap (`flutter_map` + `geolocator`), filter akurasi GPS & elevasi, serta pause/resume tanpa menghitung jarak jeda.
- **Background Tracking & Notifikasi Langsung** (Android foreground service + WakeLock) yang menampilkan durasi, pace, dan elevasi secara real-time.
- **Route Builder Dinamis**: buat rute dengan tap di peta, mode hybrid **Ikuti Jalan (OSM pedestrian routing)** atau **Manual**, profil elevasi otomatis (Open-Meteo), dan simpan ulang rute rekaman sebagai template.
- **GPX 1.1 Import & Export** untuk berbagi atau memuat jalur pendakian dan lari.

### Gym
- **Template Latihan Dinamis** (tambah, edit, hapus gerakan beserta jumlah set, repetisi, dan *form cue*).
- **Pencatat Set & Beban**, **Auto Rest Timer (60 detik)**, **Tempo Pacer**, serta **Motion Sensor Rep Counter** berbasis akselerometer (`sensors_plus`).

### Route Share Studio
- Ekspor kartu ringkasan aktivitas ke PNG resolusi tinggi: **Photo Overlay** di atas foto pilihan atau **Transparent PNG** (stiker rute untuk IG Story / editor video).
- Pilihan 3 layout (*Minimal Bottom*, *Centered Route*, *Stats Only*), warna garis rute (Lime / Putih), **Save PNG** ke galeri, dan **Share** langsung.

### Dashboard, Statistik, Profile & Cloud Sync
- **Dashboard & Riwayat**: statistik mingguan nyata, grafik harian, kalender *streak*, filter riwayat (`All / Run / Gym / Hiking`), dan halaman detail aktivitas (peta, grafik elevasi, Share PNG, Export GPX, hapus).
- **Personal Records (PR)**: Best Run Pace, Longest Run, Longest Hike, Max Elevation, total jarak/elevasi/sesi gym, dan streak harian.
- **Offline-First Firebase Auth & Firestore**: login **1-Tap Google Sign-In** atau **Email/Password**, mode offline tetap jalan tanpa login, serta sinkronisasi dua arah ke Firestore (koordinat dioptimalkan agar aman di bawah batas ukuran dokumen).

---

## Tech Stack

| Kategori | Paket |
| --- | --- |
| Peta & Lokasi | `flutter_map`, `latlong2`, `geolocator` |
| Routing & Elevasi | OSRM Foot (`routing.openstreetmap.de`), Open-Meteo Elevation API, `http` |
| GPX & Berkas | `xml`, `file_picker`, `path_provider` |
| Media & Sensor | `image_picker`, `gal`, `share_plus`, `sensors_plus` |
| Auth & Cloud | `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in` |
| Ikon Aplikasi | `flutter_launcher_icons` |

---

## Menjalankan di Lokal (Developer)

### 1. Clone & install dependency
```bash
git clone https://github.com/Wqworld/GerakKuy.git
cd GerakKuy
flutter pub get
```

### 2. Konfigurasi Firebase (Android)
File `android/app/google-services.json` sengaja di-ignore dari Git. Untuk mengaktifkan login & sinkronisasi cloud:
1. Buat project Firebase dan daftarkan aplikasi Android dengan package name **`com.example.gerakkuy`**.
2. Unduh `google-services.json` dan taruh di `android/app/google-services.json`.
3. Di **Firebase Console → Build → Authentication**, aktifkan **Email/Password** dan **Google**.
4. Tambahkan fingerprint **SHA-1** dan **SHA-256** debug keystore kamu di *Project Settings → Your apps → Android* (wajib untuk popup Google Sign-In).
5. Buat **Firestore Database** dan terapkan Security Rules berikut agar data tiap pengguna aman:
   ```text
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{userId}/{document=**} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }
     }
   }
   ```

> Tanpa `google-services.json` yang sesuai, aplikasi tetap bisa dikembangkan untuk mode offline selama plugin Google Services disesuaikan di Gradle.

### 3. Jalankan, Uji & Build
```bash
flutter run
flutter analyze
flutter test
flutter build apk --release
```

Hasil APK rilis tersedia di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Struktur Proyek

```text
lib/
├── main.dart
├── models/       # Activity, OptionsActivity, Route/Gym templates, Gym session
├── pages/        # Home, OutdoorSetup, RouteEditor, GymSetup, ActiveTracking,
│                 # ActivitySummary, ActivityDetail, AllActivities, ShareActivity,
│                 # Auth, Profile
├── services/     # Storage, Stats/PR, Location, LiveNotification, TrackRecorder,
│                 # Routing, Elevation, GPX, MotionRepDetector, Auth, CloudSync
├── theme/        # AppColors (Obsidian dark + Neon Lime + Mint)
└── widgets/      # RouteMap, RouteOverlayPainter, ElevationProfileChart
test/             # Unit & widget tests (36 tests)
```

---

## Roadmap
- Feed sosial, follow teman, kudos/komentar, berbagi rute publik dengan *Privacy Zone*, dan aktivitas bareng (*live group*).
- Split otomatis per 1 km + peringatan pace untuk Run, serta riwayat beban (*Progressive Overload*) untuk Gym.
- Sinkronisasi cloud untuk template rute dan template Gym.
