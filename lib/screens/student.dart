import 'package:flutter/material.dart';
import '../ui.dart';

final Map<String, WidgetBuilder> studentScreens = {
  'Beranda': (_) => const HomeScreen(),
  'Notifikasi': (_) => const NotificationScreen(),
  'Jadwal': (_) => const ScheduleScreen(),
  'DetailKuliah': (_) => const CourseScreen(),
  'Profil': (_) => const ProfileScreen(),
  'Pengaturan': (_) => const SettingsScreen(),
};

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Widget _stat(String value, String label) => Expanded(
        child: AppCard([
          T(value, size: 22, weight: bold, align: TextAlign.center),
          T(label, size: 12, color: C.muted, align: TextAlign.center),
        ], padding: 10, gap: 0),
      );

  Widget _next(BuildContext context, String name, String info) => AppCard([
        InfoRow('clock', name,
            sub: info,
            trailing: chevron,
            onTap: () => go(context, 'DetailKuliah'))
      ]);

  @override
  Widget build(BuildContext context) =>
      Screen(nav: const BottomMenu.student('Beranda'), children: [
        Row(children: [
          const Circle('user', C.mint, size: 48),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                T('Halo, Mahasiswa Contoh', size: 18, weight: bold),
                T('Teknologi Informasi · Semester 5',
                    size: 12, color: C.muted),
              ],
            ),
          ),
          IconButton(
              tooltip: 'Notifikasi',
              onPressed: () => go(context, 'Notifikasi'),
              icon: const Ic('bell')),
        ]),
        AppCard(color: C.mint, border: C.mint, padding: 16, gap: 10, [
          left(const Pill('Sedang berlangsung', C.yellow)),
          const T('Pemrograman Mobile', size: 20, weight: bold),
          const T('08.00 - 09.40 · Lab 1 · Kelas A', size: 13),
          Btn('Presensi sekarang', () => go(context, 'Presensi'),
              icon: 'face'),
        ]),
        Row(children: [
          _stat('24', 'Hadir'),
          const SizedBox(width: 10),
          _stat('1', 'Izin'),
          const SizedBox(width: 10),
          _stat('1', 'Alpa'),
        ]),
        const AppCard([
          InfoRow('pin', 'Di dalam area kampus',
              sub: 'Akurasi 12 m · Fake GPS tidak terdeteksi',
              trailing: checkMark),
          InfoRow('face', 'Wajah terkunci',
              sub: 'Jam server 08.12 WITA', trailing: Ic('lock', size: 20)),
        ], padding: 10, gap: 4),
        const T('Berikutnya hari ini', size: 16, weight: bold),
        _next(context, 'Basis Data', '10.00 - 11.40 · Ruang 2.3'),
        _next(context, 'Rekayasa Perangkat Lunak',
            '13.00 - 14.40 · Ruang 3.1'),
      ]);
}

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Screen(title: 'Notifikasi', back: 'Beranda', children: [
        AppCard(color: C.yellow, border: C.yellow, [
          InfoRow('clock', 'Kelas dimulai',
              sub: 'Pemrograman Mobile, pukul 08.00')
        ]),
        AppCard([
          InfoRow('check', 'Presensi tercatat',
              sub: 'Basis Data, kemarin 10.02')
        ]),
        AppCard([
          InfoRow('cal', 'Ruang berubah', sub: 'RPL pindah ke Ruang 3.1')
        ]),
      ]);
}

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  Widget _course(BuildContext context, String name, String info,
          String status, Color color) =>
      AppCard([
        InfoRow('clock', name,
            sub: info, onTap: () => go(context, 'DetailKuliah')),
        left(Pill(status, color)),
      ]);

  @override
  Widget build(BuildContext context) => Screen(
          title: 'Jadwal kuliah',
          nav: const BottomMenu.student('Jadwal'),
          children: [
            Row(
              children: spaced([
                for (final d in const [
                  ('Sen', '14'),
                  ('Sel', '15'),
                  ('Rab', '16'),
                  ('Kam', '17'),
                  ('Jum', '18')
                ])
                  Expanded(
                    child: AppCard([
                      T(d.$1, size: 12, align: TextAlign.center),
                      T(d.$2,
                          size: 16, weight: bold, align: TextAlign.center),
                    ],
                        color: d.$1 == 'Sen' ? C.amber : C.white,
                        padding: 8,
                        gap: 0),
                  ),
              ], 8),
            ),
            _course(context, 'Pemrograman Mobile', '08.00 - 09.40 · Lab 1',
                'Berlangsung', C.yellow),
            _course(context, 'Basis Data', '10.00 - 11.40 · Ruang 2.3',
                'Akan datang', C.mint),
            _course(context, 'Rekayasa Perangkat Lunak',
                '13.00 - 14.40 · Ruang 3.1', 'Akan datang', C.mint),
          ]);
}

class CourseScreen extends StatelessWidget {
  const CourseScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Detail perkuliahan', back: 'Jadwal', children: [
        h1('Pemrograman Mobile', 22),
        const T('TI-501 · 3 SKS · Kelas A', size: 13, color: C.muted),
        const AppCard([
          InfoRow('user', 'Dosen pengampu', sub: '[Nama dosen]'),
          InfoRow('clock', 'Senin, 08.00 - 09.40',
              sub: 'Presensi dibuka selama jam kuliah'),
          InfoRow('pin', 'Lab 1, Gedung Teknik', sub: 'Radius presensi 100 m'),
        ], gap: 8),
        AppCard([
          const T('Kehadiranmu', weight: bold),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: const LinearProgressIndicator(
                value: 0.92,
                minHeight: 10,
                color: C.green,
                backgroundColor: C.line),
          ),
          const T('12 dari 13 pertemuan (92%). Minimal 75%.',
              size: 12, color: C.muted),
        ]),
        gapFill,
        Btn('Presensi', () => go(context, 'Presensi'), icon: 'face'),
        Btn.outline('Lihat riwayat', () => go(context, 'Riwayat')),
      ]);
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) => Screen(
          title: 'Profil',
          nav: const BottomMenu.student('Profil'),
          gap: 10,
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
          children: [
            const Circle('user', C.yellow, size: 88),
            center('Mahasiswa Contoh', size: 20, color: C.ink, weight: bold),
            const AppCard([
              InfoRow('lock', '0000000000', sub: 'NIM'),
              InfoRow('cal', '5 (Ganjil 2026/2027)', sub: 'Semester aktif'),
              InfoRow('home', 'Teknologi Informasi', sub: 'Program studi'),
              InfoRow('clock', 'A', sub: 'Kelas'),
              InfoRow('shield', '[Nama dosen wali]', sub: 'Dosen wali'),
              InfoRow('lock', 'HP ini (terikat)',
                  sub: 'ID perangkat: A1B2-C3D4'),
            ], padding: 12, gap: 2),
            AppCard([
              InfoRow('face', 'Data wajah',
                  sub: 'Sudah terdaftar',
                  trailing: checkMark,
                  onTap: () => go(context, 'PanduanWajah'))
            ], padding: 8),
            Btn.outline('Pengaturan', () => go(context, 'Pengaturan'),
                icon: 'gear'),
          ]);
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _reminder = true;

  Widget _menu(String icon, String title,
          {String sub = '', VoidCallback? onTap}) =>
      AppCard([
        InfoRow(icon, title,
            sub: sub,
            trailing: chevron,
            onTap: onTap ?? () => toast(context, 'Belum tersambung ke server.'))
      ]);

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Pengaturan', back: 'Profil', children: [
        AppCard([
          InfoRow('bell', 'Pengingat kelas',
              sub: '15 menit sebelum mulai',
              trailing: Checkbox(
                  value: _reminder,
                  onChanged: (v) => setState(() => _reminder = v!)))
        ]),
        _menu('face', 'Daftar ulang wajah',
            sub: 'Perlu persetujuan akademik',
            onTap: () => go(context, 'PanduanWajah')),
        _menu('lock', 'Ubah kata sandi'),
        _menu('pin', 'Izin kamera dan lokasi',
            onTap: () => go(context, 'Izin')),
        _menu('shield', 'Privasi data wajah'),
        _menu('user', 'Bantuan'),
        gapFill,
        Btn.outline('Keluar', () => go(context, 'Login'), border: C.orange),
      ]);
}
