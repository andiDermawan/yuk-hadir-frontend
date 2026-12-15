import 'package:flutter/material.dart';
import '../app/app_state.dart';
import '../app/formatters.dart';
import '../domain/models/attendance_session.dart';
import '../domain/models/campus_location.dart';
import '../domain/models/leave_request.dart';
import '../ui.dart';

final Map<String, WidgetBuilder> lecturerScreens = {
  'DosenKelas': (_) => const ClassesScreen(),
  'BukaSesi': (_) => const OpenSessionScreen(),
  'Monitoring': (_) => const MonitorScreen(),
  'PresensiManual': (_) => const ManualScreen(),
  'ReviewSurat': (_) => const LettersScreen(),
  'DetailSurat': (_) => const LetterDetailScreen(),
};

Color _rosterColor(AttendanceStatus status) => switch (status) {
      AttendanceStatus.hadir => C.mint,
      AttendanceStatus.terlambat ||
      AttendanceStatus.sakit ||
      AttendanceStatus.izin =>
        C.amberSoft,
      AttendanceStatus.alpa || AttendanceStatus.belumAbsen => C.badSoft,
    };

Color _rosterDotColor(AttendanceStatus status) => switch (status) {
      AttendanceStatus.hadir => C.darkGreen,
      AttendanceStatus.terlambat ||
      AttendanceStatus.sakit ||
      AttendanceStatus.izin =>
        C.amber,
      AttendanceStatus.alpa || AttendanceStatus.belumAbsen => C.red,
    };

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      final app = AppScope.of(context);
      if (app.auth.isAuthenticated &&
          app.lecturerDashboard.classes.isEmpty &&
          !app.lecturerDashboard.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) app.loadLecturerData();
        });
      }
    }
  }

  Widget _course(BuildContext context, TodayClassSchedule cls) {
    final app = AppScope.of(context);
    final Widget action;
    final Pill statusPill;
    if (cls.sessionStatus == SessionStatus.open) {
      statusPill = const Pill('Berlangsung', C.yellow, null, C.ink, C.orange);
      action = Btn('Pantau sesi', () {
        app.selectedClass = cls;
        go(context, 'Monitoring');
      }, icon: 'user');
    } else if (cls.sessionStatus == SessionStatus.closed) {
      statusPill = const Pill('Ditutup', C.badSoft, null, C.red, C.red);
      action = Btn.outline('Lihat rekap', () {
        app.selectedClass = cls;
        go(context, 'Monitoring');
      }, icon: 'hist');
    } else {
      statusPill = const Pill('Belum dibuka', C.mintSoft, null, C.muted);
      action = Btn('Buka sesi presensi', () {
        app.selectedClass = cls;
        go(context, 'BukaSesi');
      }, icon: 'clock');
    }

    return AppCard(
      color: cls.sessionStatus == SessionStatus.open ? C.mintSoft : C.white,
      border: cls.sessionStatus == SessionStatus.open
          ? C.green.withAlpha(140)
          : C.line,
      padding: 15,
      gap: 10,
      [
        Row(
          children: [
            statusPill,
            const Spacer(),
            T(
              '${cls.classGroup} · ${cls.enrolledStudentCount} mhs',
              size: 12,
              weight: semi,
              color: C.muted,
            ),
          ],
        ),
        T(cls.courseName, size: 17, weight: bold),
        Row(
          children: [
            const Ic('clock', size: 15, color: C.muted),
            const SizedBox(width: 6),
            T(cls.scheduleTimeLabel, size: 12.5, color: C.inkSoft),
            const SizedBox(width: 12),
            const Ic('pin', size: 15, color: C.muted),
            const SizedBox(width: 6),
            Expanded(
              child: T(
                cls.location.name,
                size: 12.5,
                color: C.inkSoft,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        action,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([app.lecturerDashboard, app.lecturerLeave]),
      builder: (context, _) {
        final user = app.auth.currentUser;
        final classes = app.lecturerDashboard.classes;
        final pendingCount = app.lecturerLeave.pendingCount;
        final name = user?.fullName ?? 'Dosen';

        return Screen(
          title: 'Kelas hari ini',
          nav: BottomMenu.lecturer('Kelas', pendingLeaves: pendingCount),
          onRefresh: () => app.loadLecturerData(),
          children: [
            Row(
              children: [
                AvatarBadge(
                  name,
                  size: 46,
                  color: C.yellow,
                  textColor: C.ink,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      T(
                        'Halo, $name',
                        size: 17.5,
                        weight: bold,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      T(
                        AppFmt.fullDate(app.lecturerDashboard.serverNow),
                        size: 12,
                        color: C.muted,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (pendingCount > 0)
              NoticeBanner(
                '$pendingCount surat izin/sakit menunggu persetujuanmu.',
                icon: 'doc',
                iconColor: C.red,
                trailing: const Pill('Tinjau', C.amber),
                onTap: () => go(context, 'ReviewSurat'),
              ),
            SectionHeader(
              'Daftar kelas',
              trailing: classes.isNotEmpty
                  ? Pill('${classes.length} kelas', C.mintSoft, null,
                      C.darkGreen)
                  : null,
            ),
            if (app.lecturerDashboard.isLoading && classes.isEmpty)
              const AppCard([
                InfoRow(
                  'clock',
                  'Memuat kelas hari ini...',
                  iconColor: C.muted,
                  badgeBg: C.mintSoft,
                ),
              ])
            else if (classes.isEmpty)
              const AppCard([
                InfoRow(
                  'cal',
                  'Belum ada jadwal mengajar hari ini',
                  iconColor: C.muted,
                  badgeBg: C.paper,
                ),
              ])
            else
              for (final cls in classes) _course(context, cls),
            gapFill,
            Btn.outline(
              'Keluar',
              () async {
                final confirmed = await confirmDialog(
                  context,
                  title: 'Keluar akun dosen?',
                  message: 'Kamu perlu masuk kembali untuk mengelola sesi kelas.',
                  confirmLabel: 'Ya, keluar',
                  confirmColor: C.badSoft,
                  confirmTextColor: C.red,
                );
                if (!confirmed || !context.mounted) return;
                await app.logout();
                if (context.mounted) go(context, 'Login');
              },
              border: C.orange,
              textColor: C.red,
              icon: 'logout',
            ),
          ],
        );
      },
    );
  }
}

class OpenSessionScreen extends StatefulWidget {
  const OpenSessionScreen({super.key});

  @override
  State<OpenSessionScreen> createState() => _OpenSessionScreenState();
}

class _OpenSessionScreenState extends State<OpenSessionScreen> {
  final _duration = TextEditingController(text: '45');
  final _tolerance = TextEditingController(text: '15');
  String? _selectedLocationId;

  @override
  void initState() {
    super.initState();
    _tolerance.addListener(_onChanged);
    _duration.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tolerance.removeListener(_onChanged);
    _duration.removeListener(_onChanged);
    _duration.dispose();
    _tolerance.dispose();
    super.dispose();
  }

  Widget _presetChips(List<int> presets, TextEditingController controller) =>
      Row(
        children: spaced([
          for (final mins in presets)
            Expanded(
              child: Material(
                color: controller.text.trim() == '$mins' ? C.mint : C.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color:
                        controller.text.trim() == '$mins' ? C.green : C.line,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => controller.text = '$mins',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: T(
                      '$mins mnt',
                      size: 12,
                      weight: semi,
                      color: controller.text.trim() == '$mins'
                          ? C.darkGreen
                          : C.muted,
                      align: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
        ], 8),
      );

  Future<void> _open() async {
    final app = AppScope.of(context);
    final cls = app.selectedClass ??
        (app.lecturerDashboard.classes.isNotEmpty
            ? app.lecturerDashboard.classes.first
            : null);
    if (cls == null) {
      toast(context, 'Pilih kelas terlebih dahulu.');
      return;
    }

    final duration = int.tryParse(_duration.text.trim()) ?? 0;
    final tolerance = int.tryParse(_tolerance.text.trim()) ?? -1;
    if (duration <= 0 || tolerance < 0 || tolerance > duration) {
      toast(context, 'Periksa durasi dan batas tepat waktu.');
      return;
    }

    final locationId = _selectedLocationId ?? cls.location.id;
    final ok = await app.lecturerDashboard.openSession(
      classId: cls.classId,
      locationId: locationId,
      durationMinutes: duration,
      lateToleranceMinutes: tolerance,
    );
    if (!mounted) return;
    if (ok) {
      for (final updated in app.lecturerDashboard.classes) {
        if (updated.classId == cls.classId) {
          app.selectedClass = updated;
          break;
        }
      }
      go(context, 'Monitoring');
    } else {
      toast(
        context,
        app.lecturerDashboard.errorMessage ?? 'Gagal membuka sesi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cls = app.selectedClass ??
        (app.lecturerDashboard.classes.isNotEmpty
            ? app.lecturerDashboard.classes.first
            : null);
    final locations = app.locator.authRepository.campusLocations.isNotEmpty
        ? app.locator.authRepository.campusLocations
        : (cls != null ? [cls.location] : const <CampusLocation>[]);

    final locNames = locations.map((l) => l.name).toList();
    final activeLocId = _selectedLocationId ?? cls?.location.id;
    String? activeLocName;
    for (final l in locations) {
      if (l.id == activeLocId) {
        activeLocName = l.name;
        break;
      }
    }

    return ListenableBuilder(
      listenable: app.lecturerDashboard,
      builder: (context, _) {
        final busy = app.lecturerDashboard.isActionBusy;
        return Screen(title: 'Buka sesi', back: 'DosenKelas', children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (cls != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Pill(
                    '${cls.classGroup} · ${cls.scheduleTimeLabel}',
                    C.mintSoft,
                    null,
                    C.darkGreen,
                  ),
                ),
              h1(cls?.courseName ?? 'Buka Sesi Presensi', 20),
            ],
          ),
          AppCard(
            gap: 12,
            [
              if (locNames.isNotEmpty)
                Select(
                  'Gedung / lokasi',
                  locNames,
                  value: activeLocName,
                  onChanged: (name) {
                    for (final l in locations) {
                      if (l.name == name) {
                        setState(() => _selectedLocationId = l.id);
                        break;
                      }
                    }
                  },
                ),
              Field(
                'Durasi sesi (menit)',
                '45',
                controller: _duration,
                keyboard: TextInputType.number,
                prefixIcon: 'clock',
              ),
              _presetChips(const [30, 45, 60, 90], _duration),
              Field(
                'Batas tepat waktu (menit)',
                '15',
                controller: _tolerance,
                keyboard: TextInputType.number,
                prefixIcon: 'check',
              ),
              _presetChips(const [10, 15, 20, 30], _tolerance),
            ],
          ),
          NoticeBanner(
            '${_tolerance.text.isEmpty ? "15" : _tolerance.text} menit pertama tercatat Hadir, sisanya Terlambat sampai sesi ditutup (${_duration.text.isEmpty ? "45" : _duration.text} menit).',
            icon: 'info',
            color: C.mintSoft,
            border: C.mint,
            iconColor: C.darkGreen,
          ),
          gapFill,
          Btn(
            busy ? 'Membuka...' : 'Buka sesi',
            busy ? null : _open,
            isLoading: busy,
            icon: 'check',
          ),
        ]);
      },
    );
  }
}

class MonitorScreen extends StatefulWidget {
  const MonitorScreen({super.key});

  @override
  State<MonitorScreen> createState() => _MonitorScreenState();
}

class _MonitorScreenState extends State<MonitorScreen> {
  String? _loadedSessionId;
  String _filter = 'Semua';

  TodayClassSchedule? _resolveClass(AppState app) {
    final selected = app.selectedClass;
    if (selected != null) {
      for (final c in app.lecturerDashboard.classes) {
        if (c.classId == selected.classId) return c;
      }
      return selected;
    }
    for (final c in app.lecturerDashboard.classes) {
      if (c.session != null) return c;
    }
    return app.lecturerDashboard.classes.isNotEmpty
        ? app.lecturerDashboard.classes.first
        : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    final cls = _resolveClass(app);
    final sessionId = cls?.session?.id;
    if (app.auth.isAuthenticated &&
        sessionId != null &&
        _loadedSessionId != sessionId) {
      _loadedSessionId = sessionId;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) app.lecturerDashboard.loadSessionRoster(sessionId);
      });
    }
  }

  Widget _student(SessionStudentRosterItem item) {
    final parts = <String>[];
    if (item.similarityScore != null) {
      parts.add('Wajah ${(item.similarityScore! * 100).toStringAsFixed(0)}%');
    }
    if (item.distanceMeters != null) {
      parts.add('${item.distanceMeters!.toStringAsFixed(0)} m');
    }
    if (item.note != null && item.note!.isNotEmpty) {
      parts.add(item.note!);
    } else if (item.method != null && parts.isEmpty) {
      parts.add(item.method!.displayName);
    }
    if (parts.isEmpty) {
      parts.add('Belum ada data');
    }

    return AppCard(
      padding: 12,
      [
        Row(
          children: [
            AvatarBadge(
              item.fullName,
              size: 40,
              color: _rosterColor(item.status),
              textColor: C.ink,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  T(item.fullName, size: 14, weight: semi),
                  const SizedBox(height: 2),
                  T(
                    '${item.nim} · ${parts.join(' · ')}',
                    size: 12,
                    color: C.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Pill(
              item.status.displayName,
              _rosterColor(item.status),
              null,
              C.ink,
              _rosterDotColor(item.status),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.lecturerDashboard,
      builder: (context, _) {
        final cls = _resolveClass(app);
        final session = cls?.session;
        final roster = app.lecturerDashboard.roster;
        final hadirCount = roster
            .where((r) =>
                r.status == AttendanceStatus.hadir ||
                r.status == AttendanceStatus.terlambat)
            .length;
        final izinCount = roster
            .where((r) =>
                r.status == AttendanceStatus.izin ||
                r.status == AttendanceStatus.sakit)
            .length;
        final belumCount = roster
            .where((r) =>
                r.status == AttendanceStatus.belumAbsen ||
                r.status == AttendanceStatus.alpa)
            .length;
        final totalCount =
            roster.isNotEmpty ? roster.length : (cls?.enrolledStudentCount ?? 0);
        final progress = totalCount > 0 ? hadirCount / totalCount : 0.0;

        final filteredRoster = roster.where((item) {
          if (_filter == 'Hadir') {
            return item.status == AttendanceStatus.hadir ||
                item.status == AttendanceStatus.terlambat;
          }
          if (_filter == 'Belum') {
            return item.status == AttendanceStatus.belumAbsen ||
                item.status == AttendanceStatus.alpa;
          }
          return true;
        }).toList();

        final String sessionInfo;
        if (session == null) {
          sessionInfo = 'Sesi belum dibuka';
        } else if (session.status == SessionStatus.open &&
            session.closesAt != null) {
          final minsLeft = session.closesAt!
              .difference(app.locator.serverTimeService.nowUtc)
              .inMinutes
              .clamp(0, 999);
          sessionInfo =
              'Sesi dibuka · sisa $minsLeft menit · $hadirCount dari $totalCount hadir';
        } else {
          sessionInfo = 'Sesi ditutup · $hadirCount dari $totalCount hadir';
        }

        return Screen(
          title: 'Monitoring sesi',
          back: 'DosenKelas',
          gap: 10,
          onRefresh: session == null
              ? null
              : () => app.lecturerDashboard.loadSessionRoster(session.id),
          children: [
            AppCard(
              color: C.mintSoft,
              border: C.green.withAlpha(140),
              gap: 10,
              [
                Row(
                  children: [
                    Expanded(
                      child: T(
                        '${cls?.courseName ?? 'Mata Kuliah'} · ${cls?.classGroup ?? ''}',
                        size: 15.5,
                        weight: bold,
                      ),
                    ),
                    Pill(
                      session?.status == SessionStatus.open
                          ? 'Aktif'
                          : 'Selesai',
                      session?.status == SessionStatus.open
                          ? C.yellow
                          : C.white,
                      null,
                      C.ink,
                      session?.status == SessionStatus.open
                          ? C.orange
                          : C.muted,
                    ),
                  ],
                ),
                T(sessionInfo, size: 12.5, color: C.inkSoft),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    minHeight: 8,
                    color: C.darkGreen,
                    backgroundColor: C.white,
                  ),
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    T('Hadir: $hadirCount',
                        size: 11.5, weight: semi, color: C.darkGreen),
                    T('Izin/Sakit: $izinCount',
                        size: 11.5, weight: semi, color: C.inkSoft),
                    T('Belum: $belumCount',
                        size: 11.5, weight: semi, color: C.red),
                  ],
                ),
              ],
            ),
            if (roster.isNotEmpty)
              Row(
                children: spaced([
                  for (final f in const ['Semua', 'Hadir', 'Belum'])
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
                            vertical: 7,
                          ),
                          child: T(
                            f,
                            size: 12.5,
                            weight: _filter == f ? bold : semi,
                            color: _filter == f ? C.ink : C.muted,
                          ),
                        ),
                      ),
                    ),
                ], 8),
              ),
            if (app.lecturerDashboard.isLoading && roster.isEmpty)
              const AppCard([
                InfoRow(
                  'clock',
                  'Memuat daftar mahasiswa...',
                  iconColor: C.muted,
                  badgeBg: C.mintSoft,
                ),
              ])
            else if (filteredRoster.isEmpty)
              const AppCard([
                InfoRow(
                  'user',
                  'Belum ada data mahasiswa pada filter ini',
                  iconColor: C.muted,
                  badgeBg: C.paper,
                ),
              ])
            else
              for (final item in filteredRoster) _student(item),
            gapFill,
            if (session != null) ...[
              Btn('Catat manual', () {
                app.selectedClass = cls;
                go(context, 'PresensiManual');
              }, icon: 'user'),
              if (session.status == SessionStatus.open)
                Btn.outline(
                  app.lecturerDashboard.isActionBusy
                      ? 'Menutup sesi...'
                      : 'Tutup sesi',
                  app.lecturerDashboard.isActionBusy
                      ? null
                      : () async {
                          final confirmed = await confirmDialog(
                            context,
                            title: 'Tutup sesi presensi?',
                            message:
                                'Mahasiswa yang belum presensi akan otomatis tercatat Tanpa Keterangan.',
                            confirmLabel: 'Ya, tutup sesi',
                            confirmColor: C.badSoft,
                            confirmTextColor: C.red,
                          );
                          if (!confirmed || !context.mounted) return;
                          final ok = await app.lecturerDashboard
                              .closeSession(session.id);
                          if (!context.mounted) return;
                          if (ok) {
                            go(context, 'DosenKelas');
                          } else {
                            toast(
                              context,
                              app.lecturerDashboard.errorMessage ??
                                  'Gagal menutup sesi.',
                            );
                          }
                        },
                  border: C.orange,
                  textColor: C.red,
                  isLoading: app.lecturerDashboard.isActionBusy,
                ),
            ],
          ],
        );
      },
    );
  }
}

class ManualScreen extends StatefulWidget {
  const ManualScreen({super.key});

  @override
  State<ManualScreen> createState() => _ManualScreenState();
}

class _ManualScreenState extends State<ManualScreen> {
  final _reason = TextEditingController();
  String? _selectedStudentId;
  AttendanceStatus _selectedStatus = AttendanceStatus.hadir;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final app = AppScope.of(context);
    final cls = app.selectedClass;
    final sessionId = cls?.session?.id;
    final roster = app.lecturerDashboard.roster;
    final studentId = _selectedStudentId ??
        (roster.isNotEmpty ? roster.first.studentId : null);

    if (sessionId == null || studentId == null) {
      toast(context, 'Data sesi atau mahasiswa belum tersedia.');
      return;
    }
    if (_reason.text.trim().isEmpty) {
      toast(context, 'Alasan wajib diisi.');
      return;
    }

    final ok = await app.lecturerDashboard.markManualAttendance(
      sessionId: sessionId,
      studentId: studentId,
      status: _selectedStatus,
      note: _reason.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      go(context, 'Monitoring');
    } else {
      toast(
        context,
        app.lecturerDashboard.errorMessage ?? 'Gagal menyimpan presensi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final roster = app.lecturerDashboard.roster;
    final studentLabels =
        roster.map((r) => '${r.fullName} (${r.nim})').toList();
    final activeId = _selectedStudentId ??
        (roster.isNotEmpty ? roster.first.studentId : null);
    String? activeStudentLabel;
    for (final r in roster) {
      if (r.studentId == activeId) {
        activeStudentLabel = '${r.fullName} (${r.nim})';
        break;
      }
    }

    const statusOptions = [
      AttendanceStatus.hadir,
      AttendanceStatus.terlambat,
      AttendanceStatus.izin,
      AttendanceStatus.sakit,
      AttendanceStatus.alpa,
    ];

    return ListenableBuilder(
      listenable: app.lecturerDashboard,
      builder: (context, _) {
        final busy = app.lecturerDashboard.isActionBusy;
        return Screen(title: 'Presensi manual', back: 'Monitoring', children: [
          AppCard(
            gap: 12,
            [
              if (studentLabels.isNotEmpty)
                Select(
                  'Mahasiswa',
                  studentLabels,
                  value: activeStudentLabel,
                  onChanged: (label) {
                    for (final r in roster) {
                      if ('${r.fullName} (${r.nim})' == label) {
                        setState(() => _selectedStudentId = r.studentId);
                        break;
                      }
                    }
                  },
                )
              else
                const InfoRow(
                  'user',
                  'Belum ada daftar mahasiswa',
                  iconColor: C.muted,
                  badgeBg: C.paper,
                ),
              Select(
                'Status',
                statusOptions.map((s) => s.displayName).toList(),
                value: _selectedStatus.displayName,
                onChanged: (label) {
                  setState(() {
                    _selectedStatus =
                        statusOptions.firstWhere((s) => s.displayName == label);
                  });
                },
              ),
              Field(
                'Alasan (wajib)',
                'Contoh: kamera HP rusak',
                controller: _reason,
                lines: 3,
              ),
            ],
          ),
          const NoticeBanner(
            'Alasan disimpan di log audit bersama nama dosen dan waktu.',
            icon: 'shield',
          ),
          gapFill,
          Btn(
            busy ? 'Menyimpan...' : 'Simpan kehadiran',
            busy ? null : _save,
            isLoading: busy,
            icon: 'check',
          ),
        ]);
      },
    );
  }
}

class LettersScreen extends StatefulWidget {
  const LettersScreen({super.key});

  @override
  State<LettersScreen> createState() => _LettersScreenState();
}

class _LettersScreenState extends State<LettersScreen> {
  bool _loaded = false;
  String _filter = 'Semua';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      final app = AppScope.of(context);
      if (app.auth.isAuthenticated &&
          app.lecturerLeave.leaves.isEmpty &&
          !app.lecturerLeave.isLoading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) app.lecturerLeave.load();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.lecturerLeave,
      builder: (context, _) {
        final leaves = app.lecturerLeave.leaves;
        final pending = app.lecturerLeave.pendingCount;
        final filtered = leaves.where((lv) {
          if (_filter == 'Menunggu') {
            return lv.status == LeaveReviewStatus.pending;
          }
          if (_filter == 'Selesai') {
            return lv.status != LeaveReviewStatus.pending;
          }
          return true;
        }).toList();

        return Screen(
          title: 'Surat izin / sakit',
          nav: BottomMenu.lecturer('Surat', pendingLeaves: pending),
          onRefresh: () => app.lecturerLeave.load(),
          children: [
            SectionHeader(
              '$pending menunggu ditinjau',
              trailing: leaves.isNotEmpty
                  ? Pill('${leaves.length} total', C.mintSoft, null, C.darkGreen)
                  : null,
            ),
            if (leaves.isNotEmpty)
              Row(
                children: spaced([
                  for (final f in const ['Semua', 'Menunggu', 'Selesai'])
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
                            vertical: 7,
                          ),
                          child: T(
                            f,
                            size: 12.5,
                            weight: _filter == f ? bold : semi,
                            color: _filter == f ? C.ink : C.muted,
                          ),
                        ),
                      ),
                    ),
                ], 8),
              ),
            if (app.lecturerLeave.isLoading && leaves.isEmpty)
              const AppCard([
                InfoRow(
                  'clock',
                  'Memuat pengajuan surat...',
                  iconColor: C.muted,
                  badgeBg: C.mintSoft,
                ),
              ])
            else if (filtered.isEmpty)
              const AppCard([
                InfoRow(
                  'doc',
                  'Belum ada surat masuk',
                  iconColor: C.muted,
                  badgeBg: C.paper,
                ),
              ])
            else
              for (final lv in filtered)
                AppCard(
                  padding: 12,
                  onTap: () {
                    app.selectedLeave = lv;
                    go(context, 'DetailSurat');
                  },
                  [
                    InfoRow(
                      'doc',
                      lv.studentName,
                      sub:
                          '${lv.leaveType.displayName} · ${lv.courseName} · ${AppFmt.shortDate(lv.createdAt)}',
                      iconColor: switch (lv.status) {
                        LeaveReviewStatus.pending => C.amber,
                        LeaveReviewStatus.approved => C.darkGreen,
                        LeaveReviewStatus.rejected => C.red,
                      },
                      badgeBg: switch (lv.status) {
                        LeaveReviewStatus.pending => C.amberSoft,
                        LeaveReviewStatus.approved => C.mintSoft,
                        LeaveReviewStatus.rejected => C.badSoft,
                      },
                      trailing: Pill(
                        lv.status == LeaveReviewStatus.pending
                            ? 'Tinjau'
                            : lv.status.displayName,
                        switch (lv.status) {
                          LeaveReviewStatus.pending => C.yellow,
                          LeaveReviewStatus.approved => C.mint,
                          LeaveReviewStatus.rejected => C.badSoft,
                        },
                        null,
                        C.ink,
                        switch (lv.status) {
                          LeaveReviewStatus.pending => C.orange,
                          LeaveReviewStatus.approved => C.darkGreen,
                          LeaveReviewStatus.rejected => C.red,
                        },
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

class LetterDetailScreen extends StatefulWidget {
  const LetterDetailScreen({super.key});

  @override
  State<LetterDetailScreen> createState() => _LetterDetailScreenState();
}

class _LetterDetailScreenState extends State<LetterDetailScreen> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _openAttachment(LeaveRequest leave) async {
    final app = AppScope.of(context);
    if (!app.auth.isAuthenticated) {
      toast(context, 'Masuk sebagai dosen untuk mengunduh lampiran.');
      return;
    }
    try {
      final bytes = await app.downloadLeaveAttachment(leave.id);
      if (!mounted) return;
      final isImage = leave.attachmentMimeType.startsWith('image/');
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: C.paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: C.line),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                T(leave.attachmentFileName, size: 16, weight: bold),
                const SizedBox(height: 10),
                if (isImage && bytes.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      bytes,
                      height: 260,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const T(
                        'Gagal menampilkan gambar lampiran.',
                        size: 13,
                        color: C.muted,
                      ),
                    ),
                  )
                else
                  T(
                    'Berkas ${leave.attachmentMimeType} berhasil diunduh (${AppFmt.fileSize(bytes.length)}).',
                    size: 13,
                    color: C.muted,
                  ),
                const SizedBox(height: 14),
                Btn('Tutup', () => Navigator.of(ctx).pop()),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        toast(context, 'Gagal memuat lampiran surat: $e');
      }
    }
  }

  Future<void> _review(LeaveRequest leave, LeaveReviewStatus decision) async {
    if (decision == LeaveReviewStatus.rejected) {
      final confirmed = await confirmDialog(
        context,
        title: 'Tolak pengajuan surat?',
        message: 'Pengajuan surat dari ${leave.studentName} akan ditandai ditolak.',
        confirmLabel: 'Ya, tolak',
        confirmColor: C.badSoft,
        confirmTextColor: C.red,
      );
      if (!confirmed || !mounted) return;
    }
    final app = AppScope.of(context);
    final ok = await app.lecturerLeave.reviewLeave(
      leaveId: leave.id,
      decision: decision,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      go(context, 'ReviewSurat');
    } else {
      toast(
        context,
        app.lecturerLeave.errorMessage ?? 'Gagal memproses keputusan.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.lecturerLeave,
      builder: (context, _) {
        final leave = app.selectedLeave ??
            (app.lecturerLeave.leaves.isNotEmpty
                ? app.lecturerLeave.leaves.first
                : null);
        final busy = app.lecturerLeave.isSubmitting;

        return Screen(title: 'Tinjau surat', back: 'ReviewSurat', children: [
          AppCard(
            divided: true,
            gap: 10,
            [
              InfoRow(
                'user',
                leave?.studentName ?? 'Mahasiswa',
                sub: leave != null
                    ? '${leave.studentNim} · ${leave.courseName} · ${AppFmt.shortDate(leave.createdAt)}'
                    : '-',
                iconColor: C.darkGreen,
                badgeBg: C.mintSoft,
                trailing: Pill(
                  leave?.leaveType.displayName ?? 'Sakit',
                  C.yellow,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const T('Alasan pengajuan', size: 12, weight: semi, color: C.muted),
                  const SizedBox(height: 4),
                  T(leave?.reason ?? '-', size: 13.5),
                ],
              ),
            ],
          ),
          Preview(
            'doc',
            leave != null ? leave.attachmentFileName : 'lampiran-surat.pdf',
            subtitle: leave != null
                ? 'Ukuran berkas ${AppFmt.fileSize(leave.attachmentSizeBytes)} · Ketuk untuk lihat'
                : 'Berkas lampiran surat',
            height: 156,
            iconSize: 64,
            onTap: leave == null ? null : () => _openAttachment(leave),
          ),
          Field(
            'Catatan (opsional)',
            'Tulis catatan bila perlu',
            controller: _note,
            lines: 3,
          ),
          gapFill,
          if (leave != null && leave.status == LeaveReviewStatus.pending) ...[
            Btn(
              busy ? 'Memproses...' : 'Setujui',
              busy ? null : () => _review(leave, LeaveReviewStatus.approved),
              isLoading: busy,
              icon: 'check',
            ),
            Btn.outline(
              'Tolak',
              busy ? null : () => _review(leave, LeaveReviewStatus.rejected),
              border: C.orange,
              textColor: C.red,
              icon: 'x',
            ),
          ] else
            Btn(
              'Kembali ke daftar surat',
              () => go(context, 'ReviewSurat'),
              icon: 'back',
            ),
        ]);
      },
    );
  }
}
