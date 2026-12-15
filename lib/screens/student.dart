import 'package:flutter/material.dart';
import '../app/app_state.dart';
import '../app/formatters.dart';
import '../data/models/api_exception.dart';
import '../domain/models/attendance_session.dart';
import '../ui.dart';

final Map<String, WidgetBuilder> studentScreens = {
  'Beranda': (_) => const HomeScreen(),
  'Notifikasi': (_) => const NotificationScreen(),
  'Jadwal': (_) => const ScheduleScreen(),
  'DetailKuliah': (_) => const CourseScreen(),
  'Profil': (_) => const ProfileScreen(),
  'Pengaturan': (_) => const SettingsScreen(),
};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      final app = AppScope.of(context);
      if (app.auth.isAuthenticated &&
          app.studentDashboard.classes.isEmpty &&
          !app.studentDashboard.isLoadingClasses) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) app.loadStudentData();
        });
      }
    }
  }

  Widget _stat(String value, String label, Color dotColor, Color tint) =>
      Expanded(
        child: AppCard(
          color: C.white,
          padding: 12,
          gap: 4,
          [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                T(label, size: 12, weight: semi, color: C.muted),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 4),
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: T(value, size: 22, weight: bold, align: TextAlign.center),
            ),
          ],
        ),
      );

  Widget _next(BuildContext context, TodayClassSchedule cls) => AppCard(
        padding: 12,
        onTap: () {
          AppScope.of(context).selectedClass = cls;
          go(context, 'DetailKuliah');
        },
        [
          InfoRow(
            'clock',
            cls.courseName,
            sub: '${cls.scheduleTimeLabel} · ${cls.location.name}',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
            trailing: chevron,
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([
        app,
        app.studentDashboard,
        app.studentHistory,
      ]),
      builder: (context, _) {
        final user = app.studentDashboard.user ?? app.auth.currentUser;
        final classes = app.studentDashboard.classes;
        final activeClass = app.activeOrFirstClass;
        final summaries = app.studentHistory.summaries;
        final hasOpenSession =
            classes.any((c) => c.sessionStatus == SessionStatus.open);

        var hadirTotal = 0;
        var izinTotal = 0;
        var alpaTotal = 0;
        for (final s in summaries) {
          hadirTotal += s.hadirCount + s.terlambatCount;
          izinTotal += s.sakitCount + s.izinCount;
          alpaTotal += s.alpaCount;
        }

        final eval = app.studentDashboard.locationEvaluation;
        final locError = app.studentDashboard.locationError;
        final isCheckingLoc = app.studentDashboard.isCheckingLocation;

        final String locTitle;
        final String locSub;
        final Widget locTrailing;
        final Color locBadgeBg;
        final Color locIconColor;
        if (isCheckingLoc) {
          locTitle = 'Memeriksa lokasi kampus...';
          locSub = 'Mengambil koordinat GPS & cek keamanan perangkat';
          locTrailing = const Pill('Cek', C.amberSoft);
          locBadgeBg = C.amberSoft;
          locIconColor = C.ink;
        } else if (eval != null) {
          locTitle = eval.isValid
              ? 'Di dalam area kampus'
              : 'Di luar area / diblokir';
          locSub = eval.isValid
              ? 'Akurasi ${eval.accuracyMeters.toStringAsFixed(0)} m · ${eval.distanceMeters.toStringAsFixed(0)} m · Tanpa Fake GPS'
              : eval.message;
          locTrailing = eval.isValid
              ? const Pill('Valid', C.mint, null, C.darkGreen, C.darkGreen)
              : const Pill('Gagal', C.bad, null, C.red, C.red);
          locBadgeBg = eval.isValid ? C.mintSoft : C.badSoft;
          locIconColor = eval.isValid ? C.darkGreen : C.red;
        } else if (locError != null) {
          locTitle = 'Lokasi belum terverifikasi';
          locSub = locError;
          locTrailing = const Pill('Cek', C.amberSoft);
          locBadgeBg = C.amberSoft;
          locIconColor = C.ink;
        } else {
          locTitle = 'Status lokasi kampus';
          locSub = 'Ketuk untuk memeriksa GPS & keamanan perangkat';
          locTrailing = const Pill('Cek', C.mintSoft);
          locBadgeBg = C.mintSoft;
          locIconColor = C.darkGreen;
        }

        final remainingClasses = activeClass == null
            ? classes
            : classes.where((c) => c.classId != activeClass.classId).toList();

        return Screen(
          nav: const BottomMenu.student('Beranda'),
          onRefresh: () => app.loadStudentData(),
          children: [
            Row(
              children: [
                AvatarBadge(user?.fullName ?? 'Mahasiswa', size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      T(
                        'Halo, ${user?.fullName ?? 'Mahasiswa'}',
                        size: 17.5,
                        weight: bold,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      T(
                        '${user?.studyProgram ?? 'Teknik Informatika'} · Semester ${user?.activeSemester ?? 4}',
                        size: 12,
                        color: C.muted,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: C.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: C.line),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => go(context, 'Notifikasi'),
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Ic('bell', size: 20),
                          if (hasOpenSession)
                            Positioned(
                              right: 9,
                              top: 9,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: C.orange,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: C.white,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (activeClass != null)
              AppCard(
                color: C.mintSoft,
                border: C.green.withAlpha(140),
                padding: 16,
                gap: 10,
                [
                  Row(
                    children: [
                      Pill(
                        activeClass.hasSubmittedAttendance
                            ? 'Tercatat: ${activeClass.myAttendanceStatus.displayName}'
                            : activeClass.sessionStatus.displayName,
                        activeClass.hasSubmittedAttendance
                            ? C.white
                            : (activeClass.sessionStatus == SessionStatus.open
                                ? C.yellow
                                : C.white),
                        null,
                        C.ink,
                        activeClass.hasSubmittedAttendance
                            ? C.darkGreen
                            : (activeClass.sessionStatus == SessionStatus.open
                                ? C.orange
                                : C.muted),
                      ),
                      const Spacer(),
                      T(
                        activeClass.classGroup,
                        size: 12,
                        weight: semi,
                        color: C.darkGreen,
                      ),
                    ],
                  ),
                  T(activeClass.courseName, size: 19, weight: bold),
                  Row(
                    children: [
                      const Ic('clock', size: 15, color: C.muted),
                      const SizedBox(width: 6),
                      T(
                        activeClass.scheduleTimeLabel,
                        size: 12.5,
                        color: C.inkSoft,
                      ),
                      const SizedBox(width: 12),
                      const Ic('pin', size: 15, color: C.muted),
                      const SizedBox(width: 6),
                      Expanded(
                        child: T(
                          activeClass.location.name,
                          size: 12.5,
                          color: C.inkSoft,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (activeClass.hasSubmittedAttendance)
                    Btn.outline('Lihat detail kuliah', () {
                      app.selectedClass = activeClass;
                      go(context, 'DetailKuliah');
                    })
                  else
                    Btn('Presensi sekarang', () {
                      app.selectedClass = activeClass;
                      app.remainingFaceAttempts = 3;
                      go(context, 'Presensi');
                    }, icon: 'face'),
                ],
              )
            else
              AppCard(
                color: C.mintSoft,
                border: C.mint,
                padding: 16,
                gap: 10,
                [
                  left(const Pill('Jadwal hari ini', C.yellow)),
                  T(
                    app.studentDashboard.isLoadingClasses
                        ? 'Memuat jadwal kuliah...'
                        : 'Belum ada jadwal kuliah aktif',
                    size: 17.5,
                    weight: bold,
                  ),
                  const T(
                    'Tarik ke bawah atau muat ulang untuk melihat sesi terbaru.',
                    size: 13,
                    color: C.muted,
                  ),
                  Btn.outline(
                    'Muat ulang',
                    () => app.loadStudentData(),
                    icon: 'refresh',
                  ),
                ],
              ),
            Row(
              children: [
                _stat('$hadirTotal', 'Hadir', C.green, C.mintSoft),
                const SizedBox(width: 10),
                _stat('$izinTotal', 'Izin', C.amber, C.amberSoft),
                const SizedBox(width: 10),
                _stat('$alpaTotal', 'Alpa', C.orange, C.badSoft),
              ],
            ),
            AppCard(
              divided: true,
              padding: 12,
              gap: 8,
              [
                InfoRow(
                  'pin',
                  locTitle,
                  sub: locSub,
                  iconColor: locIconColor,
                  badgeBg: locBadgeBg,
                  trailing: locTrailing,
                  onTap: () => app.studentDashboard.refreshLocationStatus(),
                ),
                InfoRow(
                  'face',
                  user?.faceIsLocked == true
                      ? 'Wajah terkunci'
                      : (user?.hasFaceProfile == true
                          ? 'Wajah terdaftar'
                          : 'Wajah belum terdaftar'),
                  sub:
                      'Jam server ${AppFmt.timeDot(app.studentDashboard.serverNow)}',
                  iconColor: C.darkGreen,
                  badgeBg: C.mintSoft,
                  trailing: Pill(
                    user?.hasFaceProfile == true ? 'Siap' : 'Daftar',
                    user?.hasFaceProfile == true ? C.mint : C.amberSoft,
                    null,
                    user?.hasFaceProfile == true ? C.darkGreen : C.ink,
                  ),
                ),
              ],
            ),
            SectionHeader(
              'Berikutnya hari ini',
              trailing: remainingClasses.isNotEmpty
                  ? Pill('${remainingClasses.length} kelas', C.mintSoft, null,
                      C.darkGreen)
                  : null,
            ),
            if (remainingClasses.isEmpty)
              const AppCard([
                InfoRow(
                  'cal',
                  'Tidak ada jadwal lain hari ini',
                  sub: 'Semua kelas hari ini sudah ditampilkan di atas',
                  iconColor: C.muted,
                  badgeBg: C.paper,
                ),
              ])
            else
              for (final cls in remainingClasses) _next(context, cls),
          ],
        );
      },
    );
  }
}

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      final app = AppScope.of(context);
      if (app.auth.isAuthenticated && app.notifications.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) app.loadNotifications();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([app, app.studentDashboard]),
      builder: (context, _) {
        final openClasses = app.studentDashboard.classes
            .where((c) => c.sessionStatus == SessionStatus.open)
            .toList();
        final serverItems = app.notifications;
        final recentRecords = app.studentHistory.records.take(3).toList();
        final leaves = app.studentLeave.leaves.take(2).toList();
        final showFallbackHistory = serverItems.isEmpty;
        final isEmpty = openClasses.isEmpty &&
            serverItems.isEmpty &&
            recentRecords.isEmpty &&
            leaves.isEmpty;

        return Screen(
          title: 'Notifikasi',
          back: 'Beranda',
          onRefresh: app.auth.isAuthenticated
              ? () => app.loadNotifications()
              : null,
          children: [
            if (openClasses.isNotEmpty) ...[
              const SectionHeader('Perlu tindakan'),
              for (final cls in openClasses)
                AppCard(
                  color: C.amberSoft,
                  border: C.yellow,
                  onTap: () {
                    app.selectedClass = cls;
                    go(context, 'Presensi');
                  },
                  [
                    InfoRow(
                      'clock',
                      'Sesi presensi dibuka',
                      sub: '${cls.courseName} · ${cls.scheduleTimeLabel}',
                      iconColor: C.red,
                      badgeBg: C.white,
                      trailing: const Pill('Presensi', C.amber),
                    ),
                  ],
                ),
            ],
            if (serverItems.isNotEmpty) ...[
              const SectionHeader('Notifikasi server'),
              for (final item in serverItems)
                AppCard([
                  InfoRow(
                    item.type.contains('leave') ? 'doc' : 'bell',
                    item.title,
                    sub:
                        '${item.body} · ${AppFmt.shortDateTime(item.createdAt)}',
                    iconColor: C.darkGreen,
                    badgeBg: C.mintSoft,
                  ),
                ]),
            ] else if (showFallbackHistory &&
                (recentRecords.isNotEmpty || leaves.isNotEmpty)) ...[
              const SectionHeader('Aktivitas terbaru'),
              for (final rec in recentRecords)
                AppCard(
                  onTap: () {
                    app.selectedRecord = rec;
                    go(context, 'DetailRiwayat');
                  },
                  [
                    InfoRow(
                      'check',
                      'Presensi ${rec.status.displayName.toLowerCase()}',
                      sub:
                          '${rec.courseName}, ${AppFmt.shortDateTime(rec.recordedAt)}',
                      iconColor: C.darkGreen,
                      badgeBg: C.mintSoft,
                      trailing: chevron,
                    ),
                  ],
                ),
              for (final lv in leaves)
                AppCard([
                  InfoRow(
                    'doc',
                    'Surat ${lv.leaveType.displayName}',
                    sub: '${lv.courseName} · ${lv.status.displayName}',
                    iconColor: C.inkSoft,
                    badgeBg: C.amberSoft,
                  ),
                ]),
            ],
            if (isEmpty)
              const AppCard([
                InfoRow(
                  'bell',
                  'Belum ada notifikasi baru',
                  sub: 'Info sesi kelas dan status presensi akan muncul di sini',
                  iconColor: C.muted,
                  badgeBg: C.mintSoft,
                ),
              ]),
          ],
        );
      },
    );
  }
}

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  String? _selectedDay;

  Widget _course(BuildContext context, TodayClassSchedule cls) {
    final Color pillColor;
    final Color dotColor;
    final String pillLabel;
    if (cls.hasSubmittedAttendance) {
      pillLabel = 'Tercatat: ${cls.myAttendanceStatus.displayName}';
      pillColor = C.mint;
      dotColor = C.darkGreen;
    } else if (cls.sessionStatus == SessionStatus.open) {
      pillLabel = 'Berlangsung';
      pillColor = C.yellow;
      dotColor = C.orange;
    } else if (cls.sessionStatus == SessionStatus.closed) {
      pillLabel = 'Ditutup';
      pillColor = C.badSoft;
      dotColor = C.red;
    } else {
      pillLabel = 'Akan datang';
      pillColor = C.mintSoft;
      dotColor = C.muted;
    }
    return AppCard(
      border: cls.sessionStatus == SessionStatus.open ? C.amber : C.line,
      onTap: () {
        AppScope.of(context).selectedClass = cls;
        go(context, 'DetailKuliah');
      },
      [
        InfoRow(
          'clock',
          cls.courseName,
          sub:
              '${cls.scheduleTimeLabel} · ${cls.location.name} · ${cls.lecturerName}',
          iconColor: C.darkGreen,
          badgeBg: cls.sessionStatus == SessionStatus.open
              ? C.amberSoft
              : C.mintSoft,
          trailing: chevron,
        ),
        Row(
          children: [
            Pill(pillLabel, pillColor, null, C.ink, dotColor),
            const Spacer(),
            T(cls.classGroup, size: 12, color: C.muted, weight: semi),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.studentDashboard.serverNow;
    final todayShort = AppFmt.shortWeekday(now);
    final defaultDay =
        (todayShort == 'Sab' || todayShort == 'Min') ? 'Sen' : todayShort;
    final activeDay = _selectedDay ?? defaultDay;
    final monday = now.toLocal().subtract(
          Duration(days: (now.toLocal().weekday - 1).clamp(0, 6)),
        );
    final weekDays = [
      for (var i = 0; i < 5; i++)
        (
          AppFmt.shortWeekday(monday.add(Duration(days: i))),
          '${monday.add(Duration(days: i)).day}',
        ),
    ];

    return ListenableBuilder(
      listenable: app.studentDashboard,
      builder: (context, _) {
        final classes = app.studentDashboard.classes;
        final isTodaySelected = activeDay == defaultDay;
        return Screen(
          title: 'Jadwal kuliah',
          nav: const BottomMenu.student('Jadwal'),
          onRefresh: () => app.studentDashboard.loadTodayClasses(),
          children: [
            Row(
              children: spaced([
                for (final d in weekDays)
                  Expanded(
                    child: AppCard(
                      color: d.$1 == activeDay ? C.amber : C.white,
                      border: d.$1 == activeDay ? C.amber : C.line,
                      padding: 10,
                      gap: 2,
                      onTap: () => setState(() => _selectedDay = d.$1),
                      [
                        T(
                          d.$1,
                          size: 11.5,
                          weight: semi,
                          color: C.inkSoft,
                          align: TextAlign.center,
                        ),
                        T(d.$2, size: 16, weight: bold, align: TextAlign.center),
                      ],
                    ),
                  ),
              ], 8),
            ),
            SectionHeader(
              isTodaySelected ? AppFmt.fullDate(now) : 'Hari $activeDay',
              trailing: isTodaySelected && classes.isNotEmpty
                  ? Pill('${classes.length} mata kuliah', C.mintSoft, null,
                      C.darkGreen)
                  : null,
            ),
            if (!isTodaySelected)
              const AppCard([
                InfoRow(
                  'cal',
                  'Menampilkan jadwal hari aktif',
                  sub: 'Pilih hari ini untuk melihat daftar sesi presensi aktif',
                  iconColor: C.muted,
                  badgeBg: C.paper,
                ),
              ])
            else if (classes.isEmpty)
              const AppCard([
                InfoRow(
                  'cal',
                  'Belum ada jadwal hari ini',
                  sub: 'Masuk sebagai mahasiswa untuk melihat jadwal aktif',
                  iconColor: C.muted,
                  badgeBg: C.paper,
                ),
              ])
            else
              for (final cls in classes) _course(context, cls),
          ],
        );
      },
    );
  }
}

class CourseScreen extends StatelessWidget {
  const CourseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final cls = app.activeOrFirstClass;
    final summary = cls == null
        ? null
        : app.studentHistory.summaries
            .where((s) => s.courseCode == cls.courseCode)
            .firstOrNull;
    final pct = summary != null
        ? (summary.attendancePercentage / 100.0).clamp(0.0, 1.0)
        : 0.0;
    final pctText =
        summary != null ? '${summary.attendancePercentage.toStringAsFixed(0)}%' : '0%';
    final hadirMeetings =
        summary != null ? (summary.hadirCount + summary.terlambatCount) : 0;
    final totalMeetings = summary?.totalMeetings ?? 0;
    final meetsMinimum =
        summary == null || summary.attendancePercentage >= 75;

    return Screen(title: 'Detail perkuliahan', back: 'Jadwal', children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cls != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Pill(
                '${cls.courseCode} · Semester ${cls.semester} · ${cls.classGroup}',
                C.mintSoft,
                null,
                C.darkGreen,
              ),
            ),
          h1(cls?.courseName ?? 'Detail Kuliah', 22),
          if (cls == null)
            const T('Pilih mata kuliah dari jadwal', size: 13, color: C.muted),
        ],
      ),
      AppCard(
        divided: true,
        gap: 8,
        [
          InfoRow(
            'user',
            'Dosen pengampu',
            sub: cls?.lecturerName ?? '-',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
          ),
          InfoRow(
            'clock',
            cls?.scheduleTimeLabel ?? '-',
            sub: cls?.sessionStatus == SessionStatus.open
                ? 'Presensi sedang dibuka dosen'
                : 'Presensi dibuka saat sesi berlangsung',
            iconColor: C.darkGreen,
            badgeBg: cls?.sessionStatus == SessionStatus.open
                ? C.amberSoft
                : C.mintSoft,
          ),
          InfoRow(
            'pin',
            cls?.location.name ?? '-',
            sub: cls != null
                ? 'Radius presensi ${cls.location.radiusMeters.toStringAsFixed(0)} m'
                : 'Radius presensi 100 m',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
          ),
        ],
      ),
      AppCard(
        gap: 10,
        [
          Row(
            children: [
              const Expanded(child: T('Kehadiranmu', size: 15, weight: bold)),
              Pill(
                pctText,
                meetsMinimum ? C.mint : C.badSoft,
                null,
                meetsMinimum ? C.darkGreen : C.red,
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 10,
              color: meetsMinimum ? C.green : C.orange,
              backgroundColor: C.line,
            ),
          ),
          T(
            totalMeetings > 0
                ? '$hadirMeetings dari $totalMeetings pertemuan ($pctText). Minimal syarat UAS 75%.'
                : 'Belum ada rekap pertemuan.',
            size: 12.5,
            color: C.muted,
          ),
        ],
      ),
      gapFill,
      Btn(
        'Presensi',
        cls == null
            ? null
            : () {
                app.selectedClass = cls;
                app.remainingFaceAttempts = 3;
                go(context, 'Presensi');
              },
        icon: 'face',
      ),
      Btn.outline('Lihat riwayat', () => go(context, 'Riwayat'), icon: 'hist'),
    ]);
  }
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final user = app.studentDashboard.user ?? app.auth.currentUser;
    final deviceId = user?.boundDeviceId ?? 'Belum terikat';
    final name = user?.fullName ?? 'Mahasiswa';

    return Screen(
      title: 'Profil',
      nav: const BottomMenu.student('Profil'),
      gap: 12,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      children: [
        Center(
          child: Column(
            children: [
              AvatarBadge(
                name,
                size: 80,
                color: C.yellow,
                textColor: C.ink,
              ),
              const SizedBox(height: 10),
              T(name, size: 19, weight: bold, align: TextAlign.center),
              const SizedBox(height: 4),
              Pill(
                'NIM ${user?.identifier ?? '-'}',
                C.mintSoft,
                null,
                C.darkGreen,
              ),
            ],
          ),
        ),
        AppCard(
          divided: true,
          padding: 12,
          gap: 6,
          [
            InfoRow(
              'cal',
              '${user?.activeSemester ?? '-'}',
              sub: 'Semester aktif',
              iconColor: C.darkGreen,
              badgeBg: C.mintSoft,
            ),
            InfoRow(
              'home',
              user?.studyProgram ?? '-',
              sub: 'Program studi',
              iconColor: C.darkGreen,
              badgeBg: C.mintSoft,
            ),
            InfoRow(
              'clock',
              user?.classGroup ?? '-',
              sub: 'Kelas',
              iconColor: C.darkGreen,
              badgeBg: C.mintSoft,
            ),
            InfoRow(
              'shield',
              user?.email ?? '-',
              sub: 'Email akademik',
              iconColor: C.darkGreen,
              badgeBg: C.mintSoft,
            ),
            InfoRow(
              'lock',
              user?.boundDeviceId != null
                  ? 'HP ini (terikat)'
                  : 'Belum terikat',
              sub: 'ID perangkat: $deviceId',
              iconColor: C.darkGreen,
              badgeBg: C.mintSoft,
            ),
          ],
        ),
        AppCard(
          padding: 12,
          onTap: () => go(context, 'PanduanWajah'),
          [
            InfoRow(
              'face',
              'Data wajah',
              sub: user?.faceIsLocked == true
                  ? 'Sudah terdaftar & terkunci'
                  : (user?.hasFaceProfile == true
                      ? 'Sudah terdaftar'
                      : 'Belum terdaftar'),
              iconColor: C.darkGreen,
              badgeBg: C.amberSoft,
              trailing: user?.hasFaceProfile == true
                  ? const Pill('Terdaftar', C.mint, null, C.darkGreen, C.darkGreen)
                  : const Pill('Daftar', C.yellow),
            ),
          ],
        ),
        Btn.outline(
          'Pengaturan',
          () => go(context, 'Pengaturan'),
          icon: 'gear',
        ),
      ],
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _loadedPrefs = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedPrefs) {
      _loadedPrefs = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) AppScope.of(context).loadReminderPreference();
      });
    }
  }

  Future<void> _showChangePasswordDialog() async {
    final app = AppScope.of(context);
    if (!app.auth.isAuthenticated) {
      toast(context, 'Masuk akun terlebih dahulu.');
      return;
    }
    final currentCtrl = TextEditingController();
    final nextCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    var submitting = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: C.paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: C.line),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const T('Ubah kata sandi', size: 18, weight: bold),
                const SizedBox(height: 12),
                Field('Kata sandi saat ini', 'Masukkan kata sandi lama',
                    controller: currentCtrl, password: true),
                const SizedBox(height: 10),
                Field('Kata sandi baru', 'Minimal 8 karakter',
                    controller: nextCtrl, password: true),
                const SizedBox(height: 10),
                Field('Konfirmasi kata sandi', 'Ulangi kata sandi baru',
                    controller: confirmCtrl, password: true),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  T(error!, size: 12.5, color: C.red, weight: semi),
                ],
                const SizedBox(height: 16),
                Btn(
                  submitting ? 'Menyimpan...' : 'Simpan kata sandi',
                  submitting
                      ? null
                      : () async {
                          if (currentCtrl.text.isEmpty ||
                              nextCtrl.text.length < 8) {
                            setDialogState(() => error =
                                'Kata sandi baru minimal 8 karakter.');
                            return;
                          }
                          if (nextCtrl.text != confirmCtrl.text) {
                            setDialogState(() => error =
                                'Konfirmasi kata sandi tidak cocok.');
                            return;
                          }
                          setDialogState(() {
                            submitting = true;
                            error = null;
                          });
                          try {
                            await app.changePassword(
                              currentPassword: currentCtrl.text,
                              newPassword: nextCtrl.text,
                            );
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (mounted) {
                              toast(context, 'Kata sandi berhasil diperbarui.');
                            }
                          } on ApiException catch (e) {
                            setDialogState(() {
                              submitting = false;
                              error = e.message;
                            });
                          } catch (e) {
                            setDialogState(() {
                              submitting = false;
                              error = 'Gagal mengubah kata sandi: $e';
                            });
                          }
                        },
                  isLoading: submitting,
                ),
                const SizedBox(height: 8),
                Btn.outline('Batal', () => Navigator.of(ctx).pop(),
                    border: C.line, textColor: C.inkSoft),
              ],
            ),
          ),
        ),
      ),
    );
    currentCtrl.dispose();
    nextCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _showFaceReregisterDialog() async {
    final app = AppScope.of(context);
    if (!app.auth.isAuthenticated) {
      go(context, 'PanduanWajah');
      return;
    }
    final user = app.auth.currentUser;
    if (user == null || !user.faceIsLocked) {
      go(context, 'PanduanWajah');
      return;
    }
    final reasonCtrl = TextEditingController();
    var submitting = false;
    String? error;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: C.paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: C.line),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const T('Ajukan daftar ulang wajah', size: 18, weight: bold),
                const SizedBox(height: 6),
                const T(
                  'Profil wajah terkunci demi keamanan. Ajukan reset ke bagian akademik dengan alasan yang jelas.',
                  size: 13,
                  color: C.muted,
                ),
                const SizedBox(height: 12),
                Field('Alasan', 'Contoh: perubahan penampilan atau ganti HP',
                    controller: reasonCtrl, lines: 3),
                if (error != null) ...[
                  const SizedBox(height: 10),
                  T(error!, size: 12.5, color: C.red, weight: semi),
                ],
                const SizedBox(height: 16),
                Btn(
                  submitting ? 'Mengirim...' : 'Kirim pengajuan',
                  submitting
                      ? null
                      : () async {
                          final reason = reasonCtrl.text.trim();
                          if (reason.length < 5) {
                            setDialogState(() => error =
                                'Tuliskan alasan minimal 5 karakter.');
                            return;
                          }
                          setDialogState(() {
                            submitting = true;
                            error = null;
                          });
                          try {
                            final msg = await app.requestFaceReregister(reason);
                            if (ctx.mounted) Navigator.of(ctx).pop();
                            if (mounted) toast(context, msg);
                          } on ApiException catch (e) {
                            setDialogState(() {
                              submitting = false;
                              error = e.message;
                            });
                          } catch (e) {
                            setDialogState(() {
                              submitting = false;
                              error = 'Gagal mengirim pengajuan: $e';
                            });
                          }
                        },
                  isLoading: submitting,
                ),
                const SizedBox(height: 8),
                Btn.outline('Batal', () => Navigator.of(ctx).pop(),
                    border: C.line, textColor: C.inkSoft),
              ],
            ),
          ),
        ),
      ),
    );
    reasonCtrl.dispose();
  }

  Future<void> _showInfoDialog(String title, String content) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: C.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: C.line),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              T(title, size: 18, weight: bold),
              const SizedBox(height: 10),
              T(content, size: 13.5, color: C.muted),
              const SizedBox(height: 16),
              Btn('Mengerti', () => Navigator.of(ctx).pop()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuRow(
    String icon,
    String title, {
    String sub = '',
    VoidCallback? onTap,
    Color badgeBg = C.mintSoft,
    Color iconColor = C.darkGreen,
  }) =>
      InfoRow(
        icon,
        title,
        sub: sub,
        iconColor: iconColor,
        badgeBg: badgeBg,
        trailing: chevron,
        onTap: onTap ??
            () => toast(context, 'Fitur diatur lewat bagian akademik.'),
      );

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) =>
          Screen(title: 'Pengaturan', back: 'Profil', gap: 12, children: [
        const SectionHeader('Preferensi'),
        AppCard(
          padding: 12,
          [
            InfoRow(
              'bell',
              'Pengingat kelas',
              sub: '15 menit sebelum mulai',
              iconColor: C.darkGreen,
              badgeBg: C.mintSoft,
              trailing: Switch.adaptive(
                value: app.reminderEnabled,
                onChanged: (v) => app.setReminderEnabled(v),
              ),
              onTap: () => app.setReminderEnabled(!app.reminderEnabled),
            ),
          ],
        ),
        const SectionHeader('Keamanan & Biometrik'),
        AppCard(
          divided: true,
          padding: 12,
          gap: 6,
          [
            _menuRow(
              'face',
              'Daftar ulang wajah',
              sub: 'Perlu persetujuan akademik',
              onTap: _showFaceReregisterDialog,
            ),
            _menuRow(
              'lock',
              'Ubah kata sandi',
              onTap: _showChangePasswordDialog,
            ),
            _menuRow(
              'pin',
              'Izin kamera dan lokasi',
              onTap: () => go(context, 'Izin'),
            ),
            _menuRow(
              'shield',
              'Privasi data wajah',
              onTap: () => _showInfoDialog(
                'Privasi Data Wajah',
                'YUKHADIR! tidak menyimpan atau mengirim foto wajah mentah ke server. '
                    'Model MobileFaceNet hanya mengekstrak vektor angka (embedding 192-D) di perangkat, '
                    'lalu menyimpannya secara terenkripsi untuk verifikasi kehadiran kuliah.',
              ),
            ),
            _menuRow(
              'user',
              'Bantuan',
              onTap: () => _showInfoDialog(
                'Bantuan Presensi',
                '1. Pastikan berada dalam radius gedung kuliah dan Fake GPS tidak aktif.\n'
                    '2. Cari pencahayaan yang cukup saat verifikasi wajah & ikuti instruksi liveness.\n'
                    '3. Jika mengganti HP atau butuh reset wajah, hubungi bagian akademik.',
              ),
            ),
          ],
        ),
        gapFill,
        Btn.outline(
          'Keluar',
          () async {
            final confirmed = await confirmDialog(
              context,
              title: 'Keluar akun?',
              message: 'Kamu perlu masuk kembali untuk melakukan presensi.',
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
      ]),
    );
  }
}
