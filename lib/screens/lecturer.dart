import 'package:flutter/material.dart';
import '../ui.dart';
import 'leave.dart';

final Map<String, WidgetBuilder> lecturerScreens = {
  'DosenKelas': (_) => const ClassesScreen(),
  'BukaSesi': (_) => const OpenSessionScreen(),
  'Monitoring': (_) => const MonitorScreen(),
  'PresensiManual': (_) => const ManualScreen(),
  'ReviewSurat': (_) => const LettersScreen(),
  'DetailSurat': (_) => const LetterDetailScreen(),
};

class ClassesScreen extends StatelessWidget {
  const ClassesScreen({super.key});

  Widget _course(String name, String info, Widget action) => AppCard([
        T(name, size: 16, weight: bold),
        T(info, size: 12, color: C.muted),
        action,
      ], gap: 8);

  @override
  Widget build(BuildContext context) => Screen(
          title: 'Kelas hari ini',
          nav: const BottomMenu.lecturer('Kelas'),
          children: [
            const T('Halo, [Nama dosen]', size: 18, weight: bold),
            _course(
                'Pemrograman Mobile',
                '08.00 - 09.40 · Lab 1 · Kelas A',
                Btn('Buka sesi presensi', () => go(context, 'BukaSesi'),
                    icon: 'clock')),
            _course('Basis Data', '10.00 - 11.40 · Ruang 2.3',
                left(const Pill('Belum dibuka', C.yellow))),
            gapFill,
            Btn.outline('Keluar', () => go(context, 'Login'),
                border: C.orange),
          ]);
}

class OpenSessionScreen extends StatefulWidget {
  const OpenSessionScreen({super.key});

  @override
  State<OpenSessionScreen> createState() => _OpenSessionScreenState();
}

class _OpenSessionScreenState extends State<OpenSessionScreen> {
  final _duration = TextEditingController(text: '45');
  final _tolerance = TextEditingController(text: '15');

  @override
  void dispose() {
    _duration.dispose();
    _tolerance.dispose();
    super.dispose();
  }

  void _open() {
    final duration = int.tryParse(_duration.text) ?? 0;
    final tolerance = int.tryParse(_tolerance.text) ?? -1;
    if (duration <= 0 || tolerance < 0 || tolerance > duration) {
      toast(context, 'Periksa durasi dan batas tepat waktu.');
      return;
    }
    go(context, 'Monitoring');
  }

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Buka sesi', back: 'DosenKelas', children: [
        h1('Pemrograman Mobile', 20),
        const Select('Gedung / lokasi',
            ['Gedung Teknik · Lab 1', 'Gedung Utama']),
        Field('Durasi sesi (menit)', '45',
            controller: _duration, keyboard: TextInputType.number),
        Field('Batas tepat waktu (menit)', '15',
            controller: _tolerance, keyboard: TextInputType.number),
        const AppCard(color: C.mint, border: C.mint, [
          T('15 menit pertama tercatat Hadir, sisanya Terlambat.', size: 13),
        ]),
        gapFill,
        Btn('Buka sesi', _open, icon: 'check'),
      ]);
}

class MonitorScreen extends StatelessWidget {
  const MonitorScreen({super.key});

  Widget _student(String name, String info, String status, Color color) =>
      AppCard([
        InfoRow('user', name, sub: info, trailing: Pill(status, color))
      ], padding: 8);

  @override
  Widget build(BuildContext context) => Screen(
          title: 'Monitoring sesi',
          back: 'DosenKelas',
          gap: 10,
          children: [
            const AppCard(color: C.mint, border: C.mint, [
              T('Pemrograman Mobile · Kelas A', size: 15, weight: bold),
              T('Sesi dibuka · sisa 32 menit · 18 dari 30 hadir', size: 12),
            ]),
            _student('Mahasiswa 1', 'Wajah 91% · 24 m', 'Hadir', C.mint),
            _student('Mahasiswa 2', 'Wajah 88% · 40 m', 'Terlambat', C.yellow),
            _student('Mahasiswa 3', 'Surat disetujui', 'Sakit', C.yellow),
            _student('Mahasiswa 4', 'Belum ada data', 'Belum', C.bad),
            gapFill,
            Btn('Catat manual', () => go(context, 'PresensiManual'),
                icon: 'user'),
            Btn.outline('Tutup sesi', () => go(context, 'DosenKelas'),
                border: C.orange),
          ]);
}

class ManualScreen extends StatefulWidget {
  const ManualScreen({super.key});

  @override
  State<ManualScreen> createState() => _ManualScreenState();
}

class _ManualScreenState extends State<ManualScreen> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Presensi manual', back: 'Monitoring', children: [
        const Select('Mahasiswa', ['Mahasiswa 4', 'Mahasiswa 5']),
        const Select('Status', ['Hadir', 'Terlambat']),
        Field('Alasan (wajib)', 'Contoh: kamera HP rusak',
            controller: _reason, lines: 3),
        const AppCard(color: C.yellow, border: C.yellow, [
          T('Alasan disimpan di log audit bersama nama dosen dan waktu.',
              size: 13),
        ]),
        gapFill,
        Btn('Simpan kehadiran', () {
          if (_reason.text.trim().isEmpty) {
            toast(context, 'Alasan wajib diisi.');
          } else {
            go(context, 'Monitoring');
          }
        }),
      ]);
}

class LettersScreen extends StatelessWidget {
  const LettersScreen({super.key});

  @override
  Widget build(BuildContext context) => Screen(
          title: 'Surat izin / sakit',
          nav: const BottomMenu.lecturer('Surat (2)'),
          children: [
            const T('2 menunggu ditinjau', size: 16, weight: bold),
            LetterItem('Mahasiswa 3', 'Sakit · Basis Data · 11 Des', 'Tinjau',
                C.yellow,
                onTap: () => go(context, 'DetailSurat')),
            LetterItem(
                'Mahasiswa 7', 'Izin · Basis Data · 11 Des', 'Tinjau', C.yellow,
                onTap: () => go(context, 'DetailSurat')),
            const LetterItem(
                'Mahasiswa 2', 'Izin · 4 Des', 'Disetujui', C.mint),
          ]);
}

class LetterDetailScreen extends StatelessWidget {
  const LetterDetailScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Tinjau surat', back: 'ReviewSurat', children: [
        const AppCard([
          InfoRow('user', 'Mahasiswa 3',
              sub: 'Basis Data · 11 Des 2026',
              trailing: Pill('Sakit', C.yellow)),
          T('Alasan: demam, disarankan istirahat.', size: 13),
        ]),
        const Preview('doc', 'surat-dokter.pdf', height: 170, iconSize: 72),
        const Field('Catatan (opsional)', 'Tulis catatan bila perlu', lines: 3),
        gapFill,
        Btn('Setujui', () => go(context, 'ReviewSurat'), icon: 'check'),
        Btn.outline('Tolak', () => go(context, 'ReviewSurat'),
            border: C.orange),
      ]);
}
