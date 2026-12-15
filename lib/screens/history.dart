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
        C.amberSoft,
      AttendanceStatus.alpa || AttendanceStatus.belumAbsen => C.badSoft,
    };

Color _statusDotColor(AttendanceStatus status) => switch (status) {
      AttendanceStatus.hadir => C.darkGreen,
      AttendanceStatus.terlambat ||
      AttendanceStatus.izin ||
      AttendanceStatus.sakit =>
        C.amber,
      AttendanceStatus.alpa || AttendanceStatus.belumAbsen => C.red,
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
          onRefresh: () => app.studentHistory.load(),
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: spaced([
                  for (final f in const [
                    'Semua',
                    'Hadir',
                    'Terlambat',
                    'Izin',
                    'Sakit',
                    'Alpa',
                  ])
                    Material(
                      color: _filter == f ? C.amber : C.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                        side: BorderSide(
                          color: _filter == f ? C.amber : C.line,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => setState(() => _filter = f),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: T(
                            f,
                            size: 13,
                            weight: _filter == f ? bold : semi,
                            color: _filter == f ? C.ink : C.muted,
                          ),
                        ),
                      ),
                    ),
                ], 8),
              ),
            ),
            if (records.isNotEmpty)
              SectionHeader(
                'Catatan kehadiran',
                trailing: Pill(
                  '${filtered.length} catatan',
                  C.mintSoft,
                  null,
                  C.darkGreen,
                ),
              ),
            if (app.studentHistory.isLoading && records.isEmpty)
              const AppCard([
                InfoRow(
                  'clock',
                  'Memuat riwayat presensi...',
                  iconColor: C.muted,
                  badgeBg: C.mintSoft,
                ),
              ])
            else if (filtered.isEmpty)
              AppCard([
                InfoRow(
                  'hist',
                  _filter == 'Semua'
                      ? 'Belum ada catatan presensi'
                      : 'Tidak ada status $_filter',
                  sub: 'Riwayat kehadiranmu akan muncul di sini',
                  iconColor: C.muted,
                  badgeBg: C.paper,
                ),
              ])
            else
              for (final r in filtered)
                AppCard(
                  padding: 12,
                  onTap: () {
                    app.selectedRecord = r;
                    go(context, 'DetailRiwayat');
                  },
                  [
                    InfoRow(
                      'cal',
                      r.courseName,
                      sub:
                          '${AppFmt.shortDateTime(r.recordedAt)} · ${r.meetingLabel}',
                      iconColor: _statusDotColor(r.status),
                      badgeBg: _statusColor(r.status),
                      trailing: Pill(
                        r.status.displayName,
                        _statusColor(r.status),
                        null,
                        C.ink,
                        _statusDotColor(r.status),
                      ),
                    ),
                  ],
                ),
          ],
        );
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
      const Preview(
        'face',
        'Verifikasi biometrik on-device',
        subtitle: 'Data wajah diproses lokal tanpa menyimpan foto mentah',
        height: 164,
        iconSize: 72,
      ),
      left(
        Pill(
          badgeText,
          rec != null ? _statusColor(rec.status) : C.mint,
          null,
          C.ink,
          rec != null ? _statusDotColor(rec.status) : C.darkGreen,
        ),
      ),
      AttendanceSummaryCard(record: rec),
      AppCard(
        divided: true,
        gap: 8,
        [
          InfoRow(
            'shield',
            'ID presensi',
            sub: rec?.id ?? '-',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
          ),
          if (rec?.note != null && rec!.note!.isNotEmpty)
            InfoRow(
              'doc',
              'Catatan',
              sub: rec.note!,
              iconColor: C.inkSoft,
              badgeBg: C.amberSoft,
            ),
        ],
      ),
      gapFill,
      Btn('Kembali ke riwayat', () => go(context, 'Riwayat'), icon: 'back'),
    ]);
  }
}
