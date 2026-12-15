import 'package:flutter/material.dart';
import '../app/app_state.dart';
import '../app/formatters.dart';
import '../domain/models/attendance_record.dart';
import '../domain/models/attendance_session.dart';
import '../ui.dart';
import 'attendance.dart';

final Map<String, WidgetBuilder> historyScreens = {
  'Riwayat': (_) => const HistoryScreen(),
  'DetailRiwayat': (_) => const HistoryDetailScreen(),
};

Color _statusColor(AttendanceStatus status) => switch (status) {
      AttendanceStatus.hadir => C.mint,
      AttendanceStatus.terlambat ||
      AttendanceStatus.izin ||
      AttendanceStatus.sakit =>
        C.yellow,
      AttendanceStatus.alpa || AttendanceStatus.belumAbsen => C.bad,
    };

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'Semua';
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      final app = AppScope.of(context);
      if (app.auth.isAuthenticated &&
          app.studentHistory.records.isEmpty &&
          !app.studentHistory.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) app.studentHistory.load();
        });
      }
    }
  }

  bool _matchesFilter(AttendanceRecord record) {
    if (_filter == 'Semua') return true;
    return record.status.displayName == _filter;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.studentHistory,
      builder: (context, _) {
        final records = app.studentHistory.records;
        final filtered = records.where(_matchesFilter).toList();

        return Screen(
            title: 'Riwayat presensi',
            nav: const BottomMenu.student('Riwayat'),
            children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final f in const [
                  'Semua',
                  'Hadir',
                  'Terlambat',
                  'Izin',
                  'Sakit',
                  'Alpa',
                ])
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
              if (app.studentHistory.isLoading && records.isEmpty)
                const AppCard([
                  InfoRow('clock', 'Memuat riwayat presensi...')
                ])
              else if (filtered.isEmpty)
                const AppCard([
                  InfoRow('hist', 'Belum ada catatan presensi',
                      sub: 'Riwayat kehadiranmu akan muncul di sini')
                ])
              else
                for (final r in filtered)
                  AppCard([
                    InfoRow(
                      'cal',
                      r.courseName,
                      sub: '${AppFmt.shortDateTime(r.recordedAt)} · ${r.meetingLabel}',
                      trailing: Pill(
                          r.status.displayName, _statusColor(r.status)),
                      onTap: () {
                        app.selectedRecord = r;
                        go(context, 'DetailRiwayat');
                      },
                    )
                  ]),
            ]);
      },
    );
  }
}

class HistoryDetailScreen extends StatelessWidget {
  const HistoryDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final rec = app.selectedRecord;
    final badgeText = rec != null
        ? '${rec.status.displayName} · ${rec.meetingLabel}'
        : 'Detail presensi';

    return Screen(title: 'Detail presensi', back: 'Riwayat', children: [
      const Preview('face', 'Verifikasi biometrik on-device',
          height: 200, iconSize: 88),
      left(Pill(
        badgeText,
        rec != null ? _statusColor(rec.status) : C.mint,
      )),
      AttendanceSummaryCard(record: rec),
      AppCard([
        InfoRow('shield', 'ID presensi', sub: rec?.id ?? '-'),
        if (rec?.note != null && rec!.note!.isNotEmpty)
          InfoRow('doc', 'Catatan', sub: rec.note!),
      ]),
      gapFill,
      Btn('Kembali ke riwayat', () => go(context, 'Riwayat')),
    ]);
  }
}
