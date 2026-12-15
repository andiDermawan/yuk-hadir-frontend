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
        C.yellow,
      AttendanceStatus.alpa || AttendanceStatus.belumAbsen => C.bad,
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
    if (cls.sessionStatus == SessionStatus.open) {
      action = Btn('Pantau sesi', () {
        app.selectedClass = cls;
        go(context, 'Monitoring');
      }, icon: 'user');
    } else if (cls.sessionStatus == SessionStatus.closed) {
      action = Row(children: [
        const Pill('Ditutup', C.bad),
        const Spacer(),
        TextLink('Lihat rekap', () {
          app.selectedClass = cls;
          go(context, 'Monitoring');
        }, height: 36),
      ]);
    } else {
      action = Btn('Buka sesi presensi', () {
        app.selectedClass = cls;
        go(context, 'BukaSesi');
      }, icon: 'clock');
    }

    return AppCard([
      T(cls.courseName, size: 16, weight: bold),
      T('${cls.scheduleTimeLabel} · ${cls.location.name} · ${cls.classGroup}',
          size: 12, color: C.muted),
      action,
    ], gap: 8);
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

        return Screen(
            title: 'Kelas hari ini',
            nav: BottomMenu.lecturer('Kelas', pendingLeaves: pendingCount),
            children: [
              T('Halo, ${user?.fullName ?? 'Dosen'}',
                  size: 18, weight: bold),
              if (app.lecturerDashboard.isLoading && classes.isEmpty)
                const AppCard([InfoRow('clock', 'Memuat kelas hari ini...')])
              else if (classes.isEmpty)
                const AppCard([
                  InfoRow('cal', 'Belum ada jadwal mengajar hari ini')
                ])
              else
                for (final cls in classes) _course(context, cls),
              gapFill,
              Btn.outline('Keluar', () async {
                await app.logout();
                if (context.mounted) go(context, 'Login');
              }, border: C.orange),
            ]);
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
  void dispose() {
    _duration.dispose();
    _tolerance.dispose();
    super.dispose();
  }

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
      toast(context,
          app.lecturerDashboard.errorMessage ?? 'Gagal membuka sesi.');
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
          h1(cls?.courseName ?? 'Buka Sesi Presensi', 20),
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
          Field('Durasi sesi (menit)', '45',
              controller: _duration, keyboard: TextInputType.number),
          Field('Batas tepat waktu (menit)', '15',
              controller: _tolerance, keyboard: TextInputType.number),
          AppCard(color: C.mint, border: C.mint, [
            T(
              '${_tolerance.text.isEmpty ? "15" : _tolerance.text} menit pertama tercatat Hadir, sisanya Terlambat.',
              size: 13,
            ),
          ]),
          gapFill,
          Btn(busy ? 'Membuka...' : 'Buka sesi', busy ? null : _open,
              icon: 'check'),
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

    return AppCard([
      InfoRow(
        'user',
        item.fullName,
        sub: '${item.nim} · ${parts.join(' · ')}',
        trailing: Pill(item.status.displayName, _rosterColor(item.status)),
      )
    ], padding: 8);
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
        final totalCount =
            roster.isNotEmpty ? roster.length : (cls?.enrolledStudentCount ?? 0);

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
          sessionInfo =
              'Sesi ditutup · $hadirCount dari $totalCount hadir';
        }

        return Screen(
            title: 'Monitoring sesi',
            back: 'DosenKelas',
            gap: 10,
            children: [
              AppCard(color: C.mint, border: C.mint, [
                T(
                  '${cls?.courseName ?? 'Mata Kuliah'} · ${cls?.classGroup ?? ''}',
                  size: 15,
                  weight: bold,
                ),
                T(sessionInfo, size: 12),
              ]),
              if (app.lecturerDashboard.isLoading && roster.isEmpty)
                const AppCard([InfoRow('clock', 'Memuat daftar mahasiswa...')])
              else if (roster.isEmpty)
                const AppCard([
                  InfoRow('user', 'Belum ada data mahasiswa pada sesi ini')
                ])
              else
                for (final item in roster) _student(item),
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
                            final ok = await app.lecturerDashboard
                                .closeSession(session.id);
                            if (!context.mounted) return;
                            if (ok) {
                              go(context, 'DosenKelas');
                            } else {
                              toast(
                                  context,
                                  app.lecturerDashboard.errorMessage ??
                                      'Gagal menutup sesi.');
                            }
                          },
                    border: C.orange,
                  ),
              ],
            ]);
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
      toast(context,
          app.lecturerDashboard.errorMessage ?? 'Gagal menyimpan presensi.');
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
            const AppCard([
              InfoRow('user', 'Belum ada daftar mahasiswa')
            ]),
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
          Field('Alasan (wajib)', 'Contoh: kamera HP rusak',
              controller: _reason, lines: 3),
          const AppCard(color: C.yellow, border: C.yellow, [
            T('Alasan disimpan di log audit bersama nama dosen dan waktu.',
                size: 13),
          ]),
          gapFill,
          Btn(
            busy ? 'Menyimpan...' : 'Simpan kehadiran',
            busy ? null : _save,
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

        return Screen(
            title: 'Surat izin / sakit',
            nav: BottomMenu.lecturer('Surat', pendingLeaves: pending),
            children: [
              T('$pending menunggu ditinjau', size: 16, weight: bold),
              if (app.lecturerLeave.isLoading && leaves.isEmpty)
                const AppCard([InfoRow('clock', 'Memuat pengajuan surat...')])
              else if (leaves.isEmpty)
                const AppCard([
                  InfoRow('doc', 'Belum ada surat masuk')
                ])
              else
                for (final lv in leaves)
                  AppCard([
                    InfoRow(
                      'doc',
                      lv.studentName,
                      sub:
                          '${lv.leaveType.displayName} · ${lv.courseName} · ${AppFmt.shortDate(lv.createdAt)}',
                      trailing: Pill(
                        lv.status == LeaveReviewStatus.pending
                            ? 'Tinjau'
                            : lv.status.displayName,
                        switch (lv.status) {
                          LeaveReviewStatus.pending => C.yellow,
                          LeaveReviewStatus.approved => C.mint,
                          LeaveReviewStatus.rejected => C.bad,
                        },
                      ),
                      onTap: () {
                        app.selectedLeave = lv;
                        go(context, 'DetailSurat');
                      },
                    )
                  ]),
            ]);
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

  Future<void> _review(LeaveRequest leave, LeaveReviewStatus decision) async {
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
      toast(context,
          app.lecturerLeave.errorMessage ?? 'Gagal memproses keputusan.');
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
          AppCard([
            InfoRow(
              'user',
              leave?.studentName ?? 'Mahasiswa',
              sub: leave != null
                  ? '${leave.studentNim} · ${leave.courseName} · ${AppFmt.shortDate(leave.createdAt)}'
                  : '-',
              trailing: Pill(
                leave?.leaveType.displayName ?? 'Sakit',
                C.yellow,
              ),
            ),
            T('Alasan: ${leave?.reason ?? '-'}', size: 13),
          ]),
          Preview(
            'doc',
            leave != null
                ? '${leave.attachmentFileName} (${AppFmt.fileSize(leave.attachmentSizeBytes)})'
                : 'lampiran-surat.pdf',
            height: 170,
            iconSize: 72,
          ),
          Field('Catatan (opsional)', 'Tulis catatan bila perlu',
              controller: _note, lines: 3),
          gapFill,
          if (leave != null && leave.status == LeaveReviewStatus.pending) ...[
            Btn(
              busy ? 'Memproses...' : 'Setujui',
              busy ? null : () => _review(leave, LeaveReviewStatus.approved),
              icon: 'check',
            ),
            Btn.outline(
              'Tolak',
              busy ? null : () => _review(leave, LeaveReviewStatus.rejected),
              border: C.orange,
            ),
          ] else
            Btn('Kembali ke daftar surat', () => go(context, 'ReviewSurat')),
        ]);
      },
    );
  }
}
