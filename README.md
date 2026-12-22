# YUKHADIR! — Aplikasi Presensi Kuliah (Flutter)

Aplikasi mobile **Flutter + Dart** untuk sistem presensi perkuliahan **YUKHADIR!** dengan pengenalan wajah langsung di perangkat (*on-device face recognition*), deteksi *liveness*, validasi geofence GPS, pengecekan integritas perangkat, dan *device binding* 1:1 yang terhubung ke **YUKHADIR! Backend** (`/api/v1`).

---

## Fitur Utama

### Mahasiswa
- **Login & Device Binding 1:1:** Autentikasi NIM + kata sandi yang mengikat akun ke ID perangkat unik (`dev_<uuid>`) di penyimpanan aman (`flutter_secure_storage`). ID lama berbasis `android_*` (`Build.ID`) otomatis dimigrasikan ke UUID unik.
- **Pendaftaran Wajah 3 Pose:** Pemindaian wajah depan, serong kiri, dan serong kanan untuk membentuk *centroid embedding* 192-D yang disimpan terenkripsi di server.
- **Presensi Real-Time:** Kamera depan + *liveness challenge* acak + pencocokan wajah lokal + validasi waktu server (`Asia/Makassar`), akurasi GPS (≤ 50 m), serta geofence terhadap **lokasi efektif** (`effectiveLocation`: lokasi sesi yang dibuka dosen atau lokasi default kelas).
- **Proteksi Keamanan Perangkat:** Deteksi *mock location* (*Fake GPS*) dan perangkat *root/jailbreak* (`safe_device`).
- **Jadwal, Riwayat & Statistik:** Jadwal kelas hari ini & pemilihan hari dalam seminggu, ringkasan 4 status kehadiran per mata kuliah, dan detail setiap catatan presensi.
- **Surat Izin / Sakit:** Pengajuan dengan lampiran PDF/JPG/PNG (maks. 5 MB) beserta pemantauan status review dosen.
- **Pengaturan Akun:** Notifikasi & pengingat kelas, ubah kata sandi, dan pengajuan daftar ulang wajah ke Bagian Akademik.

### Dosen
- **Daftar Kelas Hari Ini:** Ringkasan mata kuliah yang diampu, jumlah mahasiswa, dan status sesi.
- **Buka & Tutup Sesi Presensi:** Memilih/mengubah lokasi ruangan, durasi sesi, dan toleransi keterlambatan. Penutupan sesi otomatis menandai mahasiswa yang belum absen sebagai `ALPA`.
- **Monitoring Roster & Presensi Manual:** Pantau status hadir mahasiswa secara *real-time* dan catat/koreksi presensi manual dengan catatan audit wajib.
- **Review Surat Izin / Sakit:** Lihat detail, unduh lampiran surat, serta setujui atau tolak pengajuan mahasiswa.

---

## Arsitektur Biometrik & Keamanan On-Device

Seluruh proses deteksi wajah dan ekstraksi *embedding* berjalan secara lokal di perangkat menggunakan **Google ML Kit Face Detection** dan **TensorFlow Lite (`assets/models/mobilefacenet.tflite`)** melalui *isolate* terpisah (`image_preprocessing_isolate.dart`):
- Foto mentah wajah **tidak pernah diunggah** ke server.
- Hanya vektor *embedding* numerik (saat registrasi) serta skor kemiripan, bukti *liveness*, koordinat GPS, dan `challenge_token` sekali pakai (saat presensi) yang dikirim ke backend.
- Kredensial sesi (`access_token`), `device_id`, dan cache *embedding* wajah disimpan di Android Keystore / iOS Keychain melalui `flutter_secure_storage`.

---

## Tech Stack & Spesifikasi Platform

| Komponen | Spesifikasi |
| :--- | :--- |
| Dart SDK / UI | `^3.13.2` · Flutter (Material 3, font `Plus Jakarta Sans`) |
| Identitas Android | `applicationId: id.ac.yukhadir.app`, `minSdk: 26`, `compileSdk: 37` |
| Networking | `dio` (`^5.11.1`) |
| Kamera & Biometrik | `camera`, `google_mlkit_face_detection`, `tflite_flutter`, `image` |
| Lokasi & Keamanan | `geolocator`, `safe_device`, `device_info_plus`, `flutter_secure_storage`, `uuid` |
| File & Izin | `file_picker`, `image_picker`, `permission_handler` |
| Pengujian | `flutter_test`, `flutter_lints` (`^6.0.0`) |

---

## Struktur Proyek

```text
yuk-hadir-frontend/
├── assets/
│   ├── fonts/                   # Plus Jakarta Sans (Regular, SemiBold, ExtraBold)
│   └── models/
│       └── mobilefacenet.tflite # Model ekstraksi embedding wajah on-device
├── lib/
│   ├── app/                     # AppConfig, AppState, ServiceLocator, formatters
│   ├── data/
│   │   ├── models/              # ApiException, AuthResult, ApiJsonMapper
│   │   ├── repositories/        # AuthRepository, AttendanceRepository, LeaveRepository
│   │   └── services/            # RemoteApiService, DeviceSecurityService, FaceDetector/Recognizer, Location, SecureStorage, ServerTime
│   ├── domain/
│   │   ├── logic/               # BiometricMath, GeofenceValidator, LivenessChallengeEngine
│   │   └── models/              # User, CampusLocation, AttendanceSession, AttendanceRecord, LeaveRequest, SecurityStatus
│   ├── screens/                 # onboarding, student, attendance, history, leave, lecturer
│   ├── view_models/             # Auth, FaceEnrollment, FaceAttendance, Student/Lecturer Dashboard/History/Leave
│   ├── icons.dart
│   ├── main.dart
│   ├── nav.dart
│   ├── theme.dart
│   └── ui.dart
└── test/
    ├── data/                    # mock_api_security_test, remote_api_service_test
    ├── domain/                  # biometric_math_test, geofence_validator_test, liveness_challenge_engine_test
    ├── helpers/                 # fake_api_service, fake_location_service
    └── widget_test.dart
```

---

## Konfigurasi Parameter (`AppConfig`)

Didefinisikan di [lib/app/app_config.dart](./lib/app/app_config.dart):

| Konstanta / Argumen | Default | Keterangan |
| :--- | :--- | :--- |
| `API_BASE_URL` (`--dart-define`) | `http://10.0.2.2:8080/api/v1` | URL base API v1 backend (`10.0.2.2` untuk Android Emulator) |
| `faceSimilarityThreshold` | `0.75` | Skor kemiripan kosinus minimum untuk lolos verifikasi wajah |
| `maxGpsAccuracyMeters` | `50.0` | Batas akurasi GPS maksimum (meter) |
| `livenessTimeout` | `8 detik` | Batas waktu per aksi *liveness* |
| `maxAttachmentBytes` | `5 MB` | Ukuran maksimum lampiran surat izin/sakit |
| `modelVersion` | `mobilefacenet_v1` | Identitas versi model TFLite yang dikirim saat enrolmen |

---

## Alur Layar & Navigasi

1. **Onboarding & Autentikasi:** Splash (`Main`) → Onboarding → Login → Izin Akses (`Izin`) → Panduan Wajah → Pindai Wajah 3 Pose → Wajah Terdaftar (atau `DeviceDitolak` jika `DEVICE_MISMATCH`).
2. **Menu Utama Mahasiswa:** Beranda, Jadwal Kuliah, Izin/Sakit, Riwayat Presensi, dan Profil (beserta Notifikasi & Pengaturan).
3. **Alur Presensi & Penanganan Gagal:** Detail Kuliah → Cek Lokasi & Keamanan HP → Verifikasi Wajah + *Liveness* → Presensi Berhasil (atau layar gagal lokasi / gagal wajah 3x percobaan).
4. **Menu Utama Dosen:** Kelas Dosen → Buka Sesi → Monitoring Roster & Presensi Manual → Review & Detail Surat Izin/Sakit.

---

## Instalasi & Cara Menjalankan

```bash
# 1. Unduh dependensi
flutter pub get

# 2. Jalankan di Android Emulator (backend lokal di localhost:8080)
flutter run

# 3. Jalankan di perangkat fisik via LAN (ganti IP dengan IP laptop/server)
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8080/api/v1

# 4. Jalankan ke backend produksi (Render)
flutter run --dart-define=API_BASE_URL=https://yuk-hadir-backend.onrender.com/api/v1
```

> Pastikan URL selalu diakhiri `/api/v1` tanpa *trailing slash*.

---

## Build Rilis Android

```bash
# APK Release
flutter build apk --release --dart-define=API_BASE_URL=https://yuk-hadir-backend.onrender.com/api/v1

# App Bundle (Play Store)
flutter build appbundle --release --dart-define=API_BASE_URL=https://yuk-hadir-backend.onrender.com/api/v1
```

---

## Pengujian & Analisis Statis

```bash
flutter analyze lib
flutter test
```

Suite pengujian mencakup logika matematika biometrik (`BiometricMath`), validasi geofence (`GeofenceValidator`), *liveness challenge engine*, kontrak API (`RemoteApiService`), serta *widget test*.

---

## Lisensi

Proyek ini dirilis di bawah lisensi [MIT](./LICENSE).
