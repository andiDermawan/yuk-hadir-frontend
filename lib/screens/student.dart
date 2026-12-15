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

  Widget _stat(String value, String label) => Expanded(
        child: AppCard([
          T(value, size: 22, weight: bold, align: TextAlign.center),
          T(label, size: 12, color: C.muted, align: TextAlign.center),
        ], padding: 10, gap: 0),
      );

  Widget _next(BuildContext context, TodayClassSchedule cls) => AppCard([
        InfoRow('clock', cls.courseName,
            sub: '${cls.scheduleTimeLabel} · ${cls.location.name}',
            trailing: chevron, onTap: () {
          AppScope.of(context).selectedClass = cls;
          go(context, 'DetailKuliah');
        })
      ]);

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
        if (isCheckingLoc) {
          locTitle = 'Memeriksa lokasi kampus...';
          locSub = 'Mengambil koordinat GPS & cek keamanan perangkat';
          locTrailing = const Pill('Cek', C.yellow);
        } else if (eval != null) {
          locTitle = eval.isValid
              ? 'Di dalam area kampus'
              : 'Di luar area / diblokir';
          locSub = eval.isValid
              ? 'Akurasi ${eval.accuracyMeters.toStringAsFixed(0)} m · ${eval.distanceMeters.toStringAsFixed(0)} m · Fake GPS tidak terdeteksi'
              : eval.message;
          locTrailing =
              eval.isValid ? checkMark : const Pill('Gagal', C.bad);
        } else if (locError != null) {
          locTitle = 'Lokasi belum terverifikasi';
          locSub = locError;
          locTrailing = const Pill('Cek', C.yellow);
        } else {
          locTitle = 'Status lokasi kampus';
          locSub = 'Ketuk untuk memeriksa GPS & keamanan perangkat';
          locTrailing = const Pill('Cek', C.mint);
        }

        final remainingClasses = activeClass == null
            ? classes
            : classes.where((c) => c.classId != activeClass.classId).toList();

        return Screen(nav: const BottomMenu.student('Beranda'), children: [
          Row(children: [
            const Circle('user', C.mint, size: 48),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  T('Halo, ${user?.fullName ?? 'Mahasiswa'}',
                      size: 18, weight: bold),
                  T(
                    '${user?.studyProgram ?? 'Teknik Informatika'} · Semester ${user?.activeSemester ?? 4}',
                    size: 12,
                    color: C.muted,
                  ),
                ],
              ),
            ),
            IconButton(
                tooltip: 'Notifikasi',
                onPressed: () => go(context, 'Notifikasi'),
                icon: const Ic('bell')),
          ]),
          if (activeClass != null)
            AppCard(color: C.mint, border: C.mint, padding: 16, gap: 10, [
              left(Pill(
                activeClass.hasSubmittedAttendance
                    ? 'Tercatat: ${activeClass.myAttendanceStatus.displayName}'
                    : activeClass.sessionStatus.displayName,
                activeClass.hasSubmittedAttendance
                    ? C.white
                    : (activeClass.sessionStatus == SessionStatus.open
                        ? C.yellow
                        : C.white),
              )),
              T(activeClass.courseName, size: 20, weight: bold),
              T(
                '${activeClass.scheduleTimeLabel} · ${activeClass.location.name} · ${activeClass.classGroup}',
                size: 13,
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
            ])
          else
            AppCard(color: C.mint, border: C.mint, padding: 16, gap: 8, [
              left(const Pill('Jadwal hari ini', C.yellow)),
              T(
                app.studentDashboard.isLoadingClasses
                    ? 'Memuat jadwal kuliah...'
                    : 'Belum ada jadwal kuliah aktif',
                size: 18,
                weight: bold,
              ),
              const T('Tarik atau muat ulang untuk melihat sesi terbaru.',
                  size: 13),
              Btn.outline('Muat ulang', () => app.loadStudentData()),
            ]),
          Row(children: [
            _stat('$hadirTotal', 'Hadir'),
            const SizedBox(width: 10),
            _stat('$izinTotal', 'Izin'),
            const SizedBox(width: 10),
            _stat('$alpaTotal', 'Alpa'),
          ]),
          AppCard([
            InfoRow('pin', locTitle,
                sub: locSub,
                trailing: locTrailing,
                onTap: () => app.studentDashboard.refreshLocationStatus()),
            InfoRow(
              'face',
              user?.faceIsLocked == true
                  ? 'Wajah terkunci'
                  : (user?.hasFaceProfile == true
                      ? 'Wajah terdaftar'
                      : 'Wajah belum terdaftar'),
              sub: 'Jam server ${AppFmt.timeDot(app.studentDashboard.serverNow)}',
              trailing: const Ic('lock', size: 20),
            ),
          ], padding: 10, gap: 4),
          if (app.studentDashboard.isMockMode && app.auth.isAuthenticated)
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
          const T('Berikutnya hari ini', size: 16, weight: bold),
          if (remainingClasses.isEmpty)
            const AppCard([
              InfoRow('cal', 'Tidak ada jadwal lain hari ini',
                  sub: 'Semua kelas hari ini sudah ditampilkan di atas')
            ])
          else
            for (final cls in remainingClasses) _next(context, cls),
        ]);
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

    return Screen(title: 'Notifikasi', back: 'Beranda', children: [
      for (final cls in openClasses)
        AppCard(color: C.yellow, border: C.yellow, [
          InfoRow('clock', 'Sesi presensi dibuka',
              sub: '${cls.courseName} · ${cls.scheduleTimeLabel}',
              onTap: () {
                app.selectedClass = cls;
                go(context, 'Presensi');
              })
        ]),
      for (final rec in recentRecords)
        AppCard([
          InfoRow('check', 'Presensi ${rec.status.displayName.toLowerCase()}',
              sub: '${rec.courseName}, ${AppFmt.shortDateTime(rec.recordedAt)}',
              onTap: () {
                app.selectedRecord = rec;
                go(context, 'DetailRiwayat');
              })
        ]),
      for (final lv in leaves)
        AppCard([
          InfoRow('doc', 'Surat ${lv.leaveType.displayName}',
              sub: '${lv.courseName} · ${lv.status.displayName}')
        ]),
      if (openClasses.isEmpty && recentRecords.isEmpty && leaves.isEmpty)
        const AppCard([
          InfoRow('bell', 'Belum ada notifikasi baru',
              sub: 'Info sesi kelas dan status presensi akan muncul di sini')
        ]),
    ]);
  }
}

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  Widget _course(BuildContext context, TodayClassSchedule cls) {
    final Color pillColor;
    final String pillLabel;
    if (cls.hasSubmittedAttendance) {
      pillLabel = 'Tercatat: ${cls.myAttendanceStatus.displayName}';
      pillColor = C.mint;
    } else if (cls.sessionStatus == SessionStatus.open) {
      pillLabel = 'Berlangsung';
      pillColor = C.yellow;
    } else if (cls.sessionStatus == SessionStatus.closed) {
      pillLabel = 'Ditutup';
      pillColor = C.bad;
    } else {
      pillLabel = 'Akan datang';
      pillColor = C.mint;
    }
    return AppCard([
      InfoRow('clock', cls.courseName,
          sub: '${cls.scheduleTimeLabel} · ${cls.location.name}',
          onTap: () {
        AppScope.of(context).selectedClass = cls;
        go(context, 'DetailKuliah');
      }),
      left(Pill(pillLabel, pillColor)),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final now = app.studentDashboard.serverNow;
    final todayShort = AppFmt.shortWeekday(now);

    return ListenableBuilder(
      listenable: app.studentDashboard,
      builder: (context, _) {
        final classes = app.studentDashboard.classes;
        return Screen(
            title: 'Jadwal kuliah',
            nav: const BottomMenu.student('Jadwal'),
            children: [
              Row(
                children: spaced([
                  for (final d in const [
                    ('Sen', '14'),
                    ('Sel', '15'),
                    ('Rab', '16'),
                    ('Kam', '17'),
                    ('Jum', '18')
                  ])
                    Expanded(
                      child: AppCard([
                        T(d.$1, size: 12, align: TextAlign.center),
                        T(d.$2,
                            size: 16, weight: bold, align: TextAlign.center),
                      ],
                          color: d.$1 == todayShort ||
                                  (todayShort == 'Sab' || todayShort == 'Min') &&
                                      d.$1 == 'Sen'
                              ? C.amber
                              : C.white,
                          padding: 8,
                          gap: 0),
                    ),
                ], 8),
              ),
              if (classes.isEmpty)
                const AppCard([
                  InfoRow('cal', 'Belum ada jadwal hari ini',
                      sub: 'Masuk sebagai mahasiswa untuk melihat jadwal aktif')
                ])
              else
                for (final cls in classes) _course(context, cls),
            ]);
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
    final hadirMeetings =
        summary != null ? (summary.hadirCount + summary.terlambatCount) : 0;
    final totalMeetings = summary?.totalMeetings ?? 0;

    return Screen(title: 'Detail perkuliahan', back: 'Jadwal', children: [
      h1(cls?.courseName ?? 'Detail Kuliah', 22),
      T(
        cls != null
            ? '${cls.courseCode} · Semester ${cls.semester} · ${cls.classGroup}'
            : 'Pilih mata kuliah dari jadwal',
        size: 13,
        color: C.muted,
      ),
      AppCard([
        InfoRow('user', 'Dosen pengampu',
            sub: cls?.lecturerName ?? '-'),
        InfoRow('clock', cls?.scheduleTimeLabel ?? '-',
            sub: cls?.sessionStatus == SessionStatus.open
                ? 'Presensi sedang dibuka dosen'
                : 'Presensi dibuka saat sesi berlangsung'),
        InfoRow('pin', cls?.location.name ?? '-',
            sub: cls != null
                ? 'Radius presensi ${cls.location.radiusMeters.toStringAsFixed(0)} m'
                : 'Radius presensi 100 m'),
      ], gap: 8),
      AppCard([
        const T('Kehadiranmu', weight: bold),
        ClipRRect(
          borderRadius: BorderRadius.circular(5),
          child: LinearProgressIndicator(
              value: pct,
              minHeight: 10,
              color: C.green,
              backgroundColor: C.line),
        ),
        T(
          totalMeetings > 0
              ? '$hadirMeetings dari $totalMeetings pertemuan (${summary!.attendancePercentage.toStringAsFixed(0)}%). Minimal 75%.'
              : 'Belum ada rekap pertemuan.',
          size: 12,
          color: C.muted,
        ),
      ]),
      gapFill,
      Btn('Presensi', cls == null ? null : () {
        app.selectedClass = cls;
        app.remainingFaceAttempts = 3;
        go(context, 'Presensi');
      }, icon: 'face'),
      Btn.outline('Lihat riwayat', () => go(context, 'Riwayat')),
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

    return Screen(
        title: 'Profil',
        nav: const BottomMenu.student('Profil'),
        gap: 10,
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
        children: [
          const Circle('user', C.yellow, size: 88),
          center(user?.fullName ?? 'Mahasiswa',
              size: 20, color: C.ink, weight: bold),
          AppCard([
            InfoRow('lock', user?.identifier ?? '-', sub: 'NIM'),
            InfoRow('cal', '${user?.activeSemester ?? '-'}',
                sub: 'Semester aktif'),
            InfoRow('home', user?.studyProgram ?? '-', sub: 'Program studi'),
            InfoRow('clock', user?.classGroup ?? '-', sub: 'Kelas'),
            InfoRow('shield', user?.email ?? '-', sub: 'Email akademik'),
            InfoRow('lock',
                user?.boundDeviceId != null ? 'HP ini (terikat)' : 'Belum terikat',
                sub: 'ID perangkat: $deviceId'),
          ], padding: 12, gap: 2),
          AppCard([
            InfoRow('face', 'Data wajah',
                sub: user?.faceIsLocked == true
                    ? 'Sudah terdaftar & terkunci'
                    : (user?.hasFaceProfile == true
                        ? 'Sudah terdaftar'
                        : 'Belum terdaftar'),
                trailing: user?.hasFaceProfile == true
                    ? checkMark
                    : const Pill('Daftar', C.yellow),
                onTap: () => go(context, 'PanduanWajah'))
          ], padding: 8),
          Btn.outline('Pengaturan', () => go(context, 'Pengaturan'),
              icon: 'gear'),
        ]);
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _reminder = true;

  Widget _menu(String icon, String title,
          {String sub = '', VoidCallback? onTap}) =>
      AppCard([
        InfoRow(icon, title,
            sub: sub,
            trailing: chevron,
            onTap: onTap ??
                () => toast(context, 'Fitur diatur lewat bagian akademik.'))
      ]);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Screen(title: 'Pengaturan', back: 'Profil', children: [
      AppCard([
        InfoRow('bell', 'Pengingat kelas',
            sub: '15 menit sebelum mulai',
            trailing: Checkbox(
                value: _reminder,
                onChanged: (v) => setState(() => _reminder = v!)))
      ]),
      _menu('face', 'Daftar ulang wajah',
          sub: 'Perlu persetujuan akademik',
          onTap: () => go(context, 'PanduanWajah')),
      _menu('lock', 'Ubah kata sandi'),
      _menu('pin', 'Izin kamera dan lokasi',
          onTap: () => go(context, 'Izin')),
      _menu('shield', 'Privasi data wajah'),
      _menu('user', 'Bantuan'),
      if (app.auth.isMockMode)
        _menu('lock', 'Reset ikatan perangkat demo',
            sub: 'Agar bisa mencoba akun mahasiswa lain di HP ini',
            onTap: () {
              app.auth.resetDemoBindings();
              toast(context, app.auth.infoMessage ?? 'Ikatan perangkat direset.');
            }),
      gapFill,
      Btn.outline('Keluar', () async {
        await app.logout();
        if (context.mounted) go(context, 'Login');
      }, border: C.orange),
    ]);
  }
}
