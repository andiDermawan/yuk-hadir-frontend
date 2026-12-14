# YUKHADIR! — Frontend UI/UX Aplikasi Presensi Perkuliahan

Aplikasi mobile berbasis **Flutter + Dart** untuk sistem presensi mahasiswa menggunakan teknologi pengenalan wajah (*Face Recognition*) dan validasi radius lokasi GPS kampus.

## Alur Navigasi & Halaman (20 Screen Lengkap)
1. **Pertama Kali Pakai**: Splash Screen -> Onboarding -> Login Mahasiswa -> Izin Akses -> Panduan Wajah -> Pindai Wajah (3 Arah) -> Wajah Terdaftar.
2. **Menu Utama (Bottom Navigation)**: Beranda (Dashboard), Jadwal Kuliah, Riwayat Presensi, dan Profil Mahasiswa.
3. **Alur Presensi & Penanganan Gagal**:
   - Detail Perkuliahan -> Cek Waktu & Radius Lokasi (Dalam Radius / Simulasi Di Luar Radius) -> Verifikasi Wajah (Simulasi Cocok / Tidak Cocok 3x Percobaan) -> Presensi Berhasil.
4. **Fitur Pendukung**: Notifikasi Akademik, Detail Riwayat Presensi, dan Pengaturan.

## Cara Menjalankan
```bash
flutter pub get
flutter run
```
