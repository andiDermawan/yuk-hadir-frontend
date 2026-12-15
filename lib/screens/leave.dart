import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../ui.dart';

final Map<String, WidgetBuilder> leaveScreens = {
  'IzinSakit': (_) => const LeaveScreen(),
  'AjukanIzin': (_) => const LeaveFormScreen(),
};

class LetterItem extends StatelessWidget {
  const LetterItem(this.name, this.info, this.status, this.color,
      {super.key, this.onTap});
  final String name;
  final String info;
  final String status;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppCard([
        InfoRow('doc', name,
            sub: info, trailing: Pill(status, color), onTap: onTap)
      ]);
}

class LeaveScreen extends StatelessWidget {
  const LeaveScreen({super.key});

  @override
  Widget build(BuildContext context) => Screen(
          title: 'Izin / Sakit',
          nav: const BottomMenu.student('Izin'),
          children: [
            Btn('Ajukan surat', () => go(context, 'AjukanIzin'), icon: 'doc'),
            const T('Pengajuanmu', size: 16, weight: bold),
            const LetterItem(
                'Basis Data', 'Sakit · 11 Des', 'Menunggu', C.yellow),
            const LetterItem(
                'Jaringan Komputer', 'Izin · 9 Des', 'Disetujui', C.mint),
            const LetterItem(
                'Pemrograman Mobile', 'Izin · 2 Des', 'Ditolak', C.bad),
          ]);
}

class LeaveFormScreen extends StatelessWidget {
  const LeaveFormScreen({super.key});

  Future<void> _photo(BuildContext context) async {
    try {
      final photo = await ImagePicker()
          .pickImage(source: ImageSource.camera, imageQuality: 70);
      if (photo != null && context.mounted) toast(context, 'Foto diambil.');
    } catch (_) {
      if (context.mounted) toast(context, 'Kamera tidak bisa dibuka.');
    }
  }

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Ajukan surat', back: 'IzinSakit', children: [
        const Select('Sesi kuliah', ['Basis Data · 11 Des', 'RPL · 10 Des']),
        const Select('Jenis', ['Sakit', 'Izin']),
        const Field('Alasan', 'Tulis alasanmu', lines: 3),
        AppCard(color: C.mint, border: C.mint, [
          InfoRow('doc', 'Lampirkan file',
              sub: 'PDF, JPG, atau PNG · maks. 5 MB',
              onTap: () => toast(context, 'Unggah file belum tersambung.')),
          InfoRow('cam', 'Foto surat',
              sub: 'Ambil dengan kamera', onTap: () => _photo(context)),
        ]),
        gapFill,
        Btn('Kirim pengajuan', () => go(context, 'IzinSakit')),
      ]);
}
