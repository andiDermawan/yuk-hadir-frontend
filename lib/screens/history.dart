import 'package:flutter/material.dart';
import '../ui.dart';
import 'attendance.dart';

final Map<String, WidgetBuilder> historyScreens = {
  'Riwayat': (_) => const HistoryScreen(),
  'DetailRiwayat': (_) => const HistoryDetailScreen(),
};

const _records = [
  ('Pemrograman Mobile', '14 Des · 08.12', 'Hadir', C.mint),
  ('Basis Data', '11 Des · 10.02', 'Hadir', C.mint),
  ('Rekayasa Perangkat Lunak', '10 Des · 13.20', 'Terlambat', C.yellow),
  ('Jaringan Komputer', '9 Des', 'Izin', C.yellow),
  ('Basis Data', '4 Des', 'Alpa', C.bad),
];

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'Semua';

  @override
  Widget build(BuildContext context) => Screen(
          title: 'Riwayat presensi',
          nav: const BottomMenu.student('Riwayat'),
          children: [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final f in const ['Semua', 'Hadir', 'Izin', 'Alpa'])
                InkWell(
                  onTap: () => setState(() => _filter = f),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: _filter == f ? C.amber : C.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: C.line),
                    ),
                    child: T(f, size: 13, weight: semi),
                  ),
                ),
            ]),
            for (final r in _records)
              if (_filter == 'Semua' || _filter == r.$3)
                AppCard([
                  InfoRow('cal', r.$1,
                      sub: r.$2,
                      trailing: Pill(r.$3, r.$4),
                      onTap: () => go(context, 'DetailRiwayat'))
                ]),
          ]);
}

class HistoryDetailScreen extends StatelessWidget {
  const HistoryDetailScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Detail presensi', back: 'Riwayat', children: [
        const Preview('face', 'Foto saat presensi',
            height: 200, iconSize: 88),
        left(const Pill('Hadir · Pertemuan 13')),
        attendanceSummary,
        const AppCard([
          InfoRow('shield', 'ID presensi', sub: 'YH-20261214-0812')
        ]),
        gapFill,
        Btn('Kembali ke riwayat', () => go(context, 'Riwayat')),
      ]);
}
