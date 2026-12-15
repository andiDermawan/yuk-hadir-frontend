import 'package:flutter/material.dart';
import '../app/app_state.dart';
import '../app/formatters.dart';
import '../data/services/location_service.dart';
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
            if (app.studentDashboard.isMockMode && app.auth.isAuthenticated)
              AppCard(
                color: C.paper,
                border: C.line,
                padding: 12,
                [
                  Select(
                    'Simulasi lokasi (uji coba)',
                    SimulationLocationMode.values.map((e) => e.label).toList(),
                    value: app.studentDashboard.simulationMode.label,
                    onChanged: (label) {
                      final mode = SimulationLocationMode.values
                          .firstWhere((e) => e.label == label);
                      app.studentDashboard.setSimulationMode(mode);
                    },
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

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final openClasses = app.studentDashboard.classes
        .where((c) => c.sessionStatus == SessionStatus.open)
        .toList();
    final recentRecords = app.studentHistory.records.take(3).toList();
    final leaves = app.studentLeave.leaves.take(2).toList();
    final isEmpty =
        openClasses.isEmpty && recentRecords.isEmpty && leaves.isEmpty;

    return Screen(title: 'Notifikasi', back: 'Beranda', children: [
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
      if (recentRecords.isNotEmpty || leaves.isNotEmpty) ...[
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
    ]);
  }
}

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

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
                      color: d.$1 == todayShort ||
                              (todayShort == 'Sab' || todayShort == 'Min') &&
                                  d.$1 == 'Sen'
                          ? C.amber
                          : C.white,
                      border: d.$1 == todayShort ||
                              (todayShort == 'Sab' || todayShort == 'Min') &&
                                  d.$1 == 'Sen'
                          ? C.amber
                          : C.line,
                      padding: 10,
                      gap: 2,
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
              AppFmt.fullDate(now),
              trailing: classes.isNotEmpty
                  ? Pill('${classes.length} mata kuliah', C.mintSoft, null,
                      C.darkGreen)
                  : null,
            ),
            if (classes.isEmpty)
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
  bool _reminder = true;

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
    return Screen(title: 'Pengaturan', back: 'Profil', gap: 12, children: [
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
              value: _reminder,
              onChanged: (v) => setState(() => _reminder = v),
            ),
            onTap: () => setState(() => _reminder = !_reminder),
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
            onTap: () => go(context, 'PanduanWajah'),
          ),
          _menuRow('lock', 'Ubah kata sandi'),
          _menuRow(
            'pin',
            'Izin kamera dan lokasi',
            onTap: () => go(context, 'Izin'),
          ),
          _menuRow('shield', 'Privasi data wajah'),
          _menuRow('user', 'Bantuan'),
        ],
      ),
      if (app.auth.isMockMode) ...[
        const SectionHeader('Mode Uji Coba'),
        AppCard(
          padding: 12,
          [
            _menuRow(
              'lock',
              'Reset ikatan perangkat demo',
              sub: 'Agar bisa mencoba akun mahasiswa lain di HP ini',
              badgeBg: C.amberSoft,
              iconColor: C.ink,
              onTap: () {
                app.auth.resetDemoBindings();
                toast(
                  context,
                  app.auth.infoMessage ?? 'Ikatan perangkat direset.',
                );
              },
            ),
          ],
        ),
      ],
      gapFill,
      Btn.outline(
        'Keluar',
        () async {
          await app.logout();
          if (context.mounted) go(context, 'Login');
        },
        border: C.orange,
        textColor: C.red,
        icon: 'logout',
      ),
    ]);
  }
}
