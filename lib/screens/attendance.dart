import 'package:flutter/material.dart';
import '../ui.dart';

final Map<String, WidgetBuilder> attendanceScreens = {
  'Presensi': (_) => const AttendanceScreen(),
  'VerifikasiWajah': (_) => const VerifyScreen(),
  'Berhasil': (_) => const SuccessScreen(),
  'GagalLokasi': (_) => const OutsideScreen(),
  'GagalWajah': (_) => const MismatchScreen(),
};

/// Gambar area kampus (contoh, belum memakai GPS asli).
class CampusMap extends StatelessWidget {
  const CampusMap({super.key, this.inside = true});
  final bool inside;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 220,
          color: C.mint,
          child: _MapContent(inside),
        ),
      );
}

class _MapContent extends StatelessWidget {
  const _MapContent(this.inside);
  final bool inside;

  @override
  Widget build(BuildContext context) => Stack(children: [
        const Positioned.fill(child: CustomPaint(painter: _RadiusPainter())),
        // Posisi pin: tengah bila di dalam, kanan bila di luar area.
        Positioned.fill(
          child: Align(
            alignment: Alignment(inside ? 0.1 : 0.82, 0),
            child: Ic('pin', size: 40, color: inside ? C.darkGreen : C.red),
          ),
        ),
        const Positioned(
            left: 12,
            bottom: 10,
            child: T('Area kampus', size: 12, weight: semi)),
      ]);
}

class _RadiusPainter extends CustomPainter {
  const _RadiusPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect =
        Rect.fromLTWH(size.width * 0.22, 20, 180, 180).deflate(1.5);
    final paint = Paint()
      ..color = C.darkGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    const dashes = 40;
    const sweep = 6.283185 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.6, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RadiusPainter old) => false;
}

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Presensi', back: 'DetailKuliah', children: [
        const T('Pemrograman Mobile', size: 18, weight: bold),
        const CampusMap(),
        const AppCard([
          InfoRow('clock', 'Sesi dibuka dosen',
              sub: '08.12, dibuka sampai 09.40', trailing: checkMark),
          InfoRow('pin', 'Di dalam radius kampus',
              sub: '35 m dari titik pusat', trailing: checkMark),
          InfoRow('shield', 'Perangkat aman',
              sub: 'Tanpa root atau Fake GPS', trailing: checkMark),
          InfoRow('face', 'Verifikasi wajah',
              sub: 'Token berlaku 60 detik',
              trailing: Pill('Menunggu', C.yellow)),
        ], gap: 8),
        gapFill,
        Btn('Verifikasi wajah', () => go(context, 'VerifikasiWajah'),
            icon: 'cam'),
        TextLink('Contoh bila di luar radius',
            () => go(context, 'GagalLokasi')),
      ]);
}

class VerifyScreen extends StatelessWidget {
  const VerifyScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Verifikasi wajah', back: 'Presensi', children: [
        const Expanded(
          child: Camera(
              'Kedipkan mata, lalu tengok kiri', 'Gerakan 1 dari 2 · sisa 8 detik'),
        ),
        Btn('Contoh: cocok', () => go(context, 'Berhasil'), icon: 'check'),
        Btn.outline('Contoh: tidak cocok', () => go(context, 'GagalWajah'),
            border: C.orange),
      ]);
}

/// Ringkasan satu presensi, dipakai juga di detail riwayat.
const attendanceSummary = AppCard([
  InfoRow('cal', 'Pemrograman Mobile', sub: 'Senin, 14 Des 2026'),
  InfoRow('clock', 'Tercatat 08.12 WITA', sub: 'Tepat waktu'),
  InfoRow('pin', 'Lab 1, di dalam radius', sub: '35 m dari titik pusat'),
  InfoRow('face', 'Wajah cocok', sub: 'Terverifikasi'),
], gap: 8);

class SuccessScreen extends StatelessWidget {
  const SuccessScreen({super.key});

  @override
  Widget build(BuildContext context) => Screen(children: [
        gapFill,
        const Circle('check', C.green, size: 120),
        center('Presensi berhasil!', size: 24, color: C.ink, weight: bold),
        center('Kehadiranmu sudah terkirim ke server.'),
        attendanceSummary,
        gapFill,
        Btn('Kembali ke Beranda', () => go(context, 'Beranda')),
        Btn.outline('Lihat riwayat', () => go(context, 'Riwayat')),
      ]);
}

class OutsideScreen extends StatelessWidget {
  const OutsideScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Presensi', back: 'Presensi', children: [
        const CampusMap(inside: false),
        center('Kamu di luar area kampus',
            size: 20, color: C.red, weight: bold),
        center('Jarakmu 420 m. Presensi hanya bisa dalam radius 100 m.'),
        const AppCard(color: C.yellow, border: C.yellow, [
          T('Pastikan GPS aktif dan akurat, lalu dekati gedung kuliah.',
              size: 13),
        ]),
        gapFill,
        Btn('Cek lokasi lagi', () => go(context, 'Presensi'), icon: 'pin'),
        Btn.outline('Kembali ke Beranda', () => go(context, 'Beranda')),
      ]);
}

class MismatchScreen extends StatelessWidget {
  const MismatchScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Verifikasi wajah', back: 'Presensi', children: [
        gapFill,
        const Circle('x', C.yellow, size: 120, iconColor: C.red),
        center('Wajah belum cocok', size: 22, color: C.red, weight: bold),
        center(
            'Cari tempat lebih terang dan lepas penutup wajah. Sisa 2 percobaan.'),
        gapFill,
        Btn('Coba lagi', () => go(context, 'VerifikasiWajah'), icon: 'cam'),
        Btn.outline('Kembali ke Beranda', () => go(context, 'Beranda')),
      ]);
}
