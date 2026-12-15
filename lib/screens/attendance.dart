import 'dart:async';
import 'package:flutter/material.dart';
import '../app/app_state.dart';
import '../app/formatters.dart';
import '../data/services/location_service.dart';
import '../domain/models/attendance_record.dart';
import '../domain/models/attendance_session.dart';
import '../domain/models/security_status.dart';
import '../ui.dart';
import '../view_models/face_attendance_view_model.dart';

final Map<String, WidgetBuilder> attendanceScreens = {
  'Presensi': (_) => const AttendanceScreen(),
  'VerifikasiWajah': (_) => const VerifyScreen(),
  'Berhasil': (_) => const SuccessScreen(),
  'GagalLokasi': (_) => const OutsideScreen(),
  'GagalWajah': (_) => const MismatchScreen(),
};

/// Visualisasi area geofence kampus sesuai status lokasi saat ini.
class CampusMap extends StatelessWidget {
  const CampusMap({super.key, this.inside = true, this.label = 'Area kampus'});
  final bool inside;
  final String label;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 204,
          decoration: BoxDecoration(
            color: C.mintSoft,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: inside ? C.mint : C.bad,
              width: 1.5,
            ),
          ),
          child: _MapContent(inside, label),
        ),
      );
}

class _MapContent extends StatelessWidget {
  const _MapContent(this.inside, this.label);
  final bool inside;
  final String label;

  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned.fill(child: CustomPaint(painter: _RadiusPainter(inside))),
        const Positioned.fill(
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: C.darkGreen,
                shape: BoxShape.circle,
              ),
              child: SizedBox(width: 10, height: 10),
            ),
          ),
        ),
        Positioned.fill(
          child: Align(
            alignment: Alignment(inside ? 0.16 : 0.84, -0.05),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: C.white,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: C.shadow,
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
                border: Border.all(
                  color: inside ? C.green : C.red,
                  width: 2,
                ),
              ),
              child: Ic(
                'pin',
                size: 24,
                color: inside ? C.darkGreen : C.red,
              ),
            ),
          ),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: Pill(
            inside ? 'Dalam radius' : 'Di luar radius',
            inside ? C.white : C.badSoft,
            null,
            inside ? C.darkGreen : C.red,
            inside ? C.green : C.red,
          ),
        ),
        Positioned(
          left: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: C.white.withAlpha(235),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: C.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Ic('pin', size: 13, color: C.darkGreen),
                const SizedBox(width: 5),
                T(label, size: 12, weight: semi),
              ],
            ),
          ),
        ),
      ]);
}

class _RadiusPainter extends CustomPainter {
  const _RadiusPainter(this.inside);
  final bool inside;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final fillPaint = Paint()
      ..color = (inside ? C.mint : C.bad).withAlpha(110)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 74, fillPaint);

    final innerPaint = Paint()
      ..color = C.white.withAlpha(130)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, 42, innerPaint);

    final rect = Rect.fromCircle(center: center, radius: 74);
    final paint = Paint()
      ..color = inside ? C.darkGreen : C.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    const dashes = 36;
    const sweep = 6.283185 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.58, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RadiusPainter old) => old.inside != inside;
}

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  bool _checked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checked) {
      _checked = true;
      final app = AppScope.of(context);
      final schedule = app.activeOrFirstClass;
      if (app.auth.isAuthenticated && schedule != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) app.checkAttendancePrerequisites(schedule);
        });
      }
    }
  }

  Future<void> _recheck(TodayClassSchedule? schedule) async {
    final app = AppScope.of(context);
    await app.checkAttendancePrerequisites(schedule);
  }

  void _proceed(BuildContext context, TodayClassSchedule? schedule) {
    final app = AppScope.of(context);
    if (schedule == null) {
      toast(context, 'Pilih kelas terlebih dahulu.');
      return;
    }
    if (schedule.hasSubmittedAttendance) {
      toast(context, 'Kamu sudah tercatat pada sesi ini.');
      return;
    }
    final session = schedule.session;
    if (session == null ||
        !session.isAcceptingAttendanceAt(app.locator.serverTimeService.nowUtc)) {
      toast(context, 'Sesi presensi belum dibuka atau sudah ditutup dosen.');
      return;
    }
    final eval = app.lastLocationEvaluation;
    if (eval != null && !eval.isValid) {
      app.lastFailureMessage = eval.message;
      go(context, 'GagalLokasi');
      return;
    }
    go(context, 'VerifikasiWajah');
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app,
      builder: (context, _) {
        final schedule = app.activeOrFirstClass;
        final session = schedule?.session;
        final isOpen = session != null &&
            session.isAcceptingAttendanceAt(
                app.locator.serverTimeService.nowUtc);
        final eval = app.lastLocationEvaluation;
        final security = app.lastDeviceSecurity;
        final inside = eval?.isValid ?? true;

        final String sessionSub;
        if (session == null) {
          sessionSub = 'Menunggu dosen membuka sesi';
        } else if (isOpen && session.openedAt != null && session.closesAt != null) {
          sessionSub =
              '${AppFmt.timeDot(session.openedAt!)}, dibuka sampai ${AppFmt.timeDot(session.closesAt!)}';
        } else {
          sessionSub = 'Sesi sudah ditutup';
        }

        final String locTitle;
        final String locSub;
        final Widget locTrailing;
        final Color locBadgeBg;
        final Color locIconColor;
        if (app.locationChecking) {
          locTitle = 'Memeriksa lokasi...';
          locSub = 'Mengukur jarak ke ${schedule?.location.name ?? "kampus"}';
          locTrailing = const Pill('Cek', C.amberSoft);
          locBadgeBg = C.amberSoft;
          locIconColor = C.ink;
        } else if (eval != null) {
          locTitle =
              eval.isValid ? 'Di dalam radius kampus' : 'Lokasi tidak valid';
          locSub = eval.isValid
              ? '${eval.distanceMeters.toStringAsFixed(0)} m dari titik pusat (akurasi ${eval.accuracyMeters.toStringAsFixed(0)} m)'
              : eval.message;
          locTrailing = eval.isValid
              ? checkMark
              : const Pill('Gagal', C.badSoft, null, C.red, C.red);
          locBadgeBg = eval.isValid ? C.mintSoft : C.badSoft;
          locIconColor = eval.isValid ? C.darkGreen : C.red;
        } else {
          locTitle = 'Cek radius kampus';
          locSub = schedule != null
              ? 'Radius ${schedule.location.radiusMeters.toStringAsFixed(0)} m · ${schedule.location.name}'
              : 'Menunggu data lokasi';
          locTrailing = const Pill('Menunggu', C.amberSoft);
          locBadgeBg = C.amberSoft;
          locIconColor = C.ink;
        }

        final deviceSecure = security?.isSecureForAttendance ?? true;

        return Screen(title: 'Presensi', back: 'DetailKuliah', children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (schedule != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Pill(
                    '${schedule.classGroup} · ${schedule.scheduleTimeLabel}',
                    C.mintSoft,
                    null,
                    C.darkGreen,
                  ),
                ),
              T(
                schedule?.courseName ?? 'Presensi Kuliah',
                size: 19,
                weight: bold,
              ),
            ],
          ),
          CampusMap(
            inside: inside,
            label: schedule?.location.name ?? 'Area kampus',
          ),
          const SectionHeader('Pemeriksaan syarat presensi'),
          AppCard(
            divided: true,
            padding: 12,
            gap: 8,
            [
              InfoRow(
                'clock',
                isOpen ? 'Sesi dibuka dosen' : 'Sesi belum dibuka',
                sub: sessionSub,
                iconColor: isOpen ? C.darkGreen : C.red,
                badgeBg: isOpen ? C.mintSoft : C.badSoft,
                trailing: isOpen
                    ? checkMark
                    : const Pill('Tutup', C.badSoft, null, C.red),
              ),
              InfoRow(
                'pin',
                locTitle,
                sub: locSub,
                iconColor: locIconColor,
                badgeBg: locBadgeBg,
                trailing: locTrailing,
              ),
              InfoRow(
                'shield',
                deviceSecure
                    ? 'Perangkat aman'
                    : 'Perangkat terdeteksi tidak aman',
                sub: deviceSecure
                    ? 'Tanpa root atau Fake GPS'
                    : 'Root/jailbreak atau Fake GPS aktif',
                iconColor: deviceSecure ? C.darkGreen : C.red,
                badgeBg: deviceSecure ? C.mintSoft : C.badSoft,
                trailing: deviceSecure
                    ? checkMark
                    : const Pill('Blokir', C.badSoft, null, C.red),
              ),
              const InfoRow(
                'face',
                'Verifikasi wajah',
                sub: 'Token challenge berlaku 60 detik',
                iconColor: C.darkGreen,
                badgeBg: C.amberSoft,
                trailing: Pill('Siap', C.amberSoft),
              ),
            ],
          ),
          if (app.auth.isMockMode && app.auth.isAuthenticated)
            AppCard(
              color: C.paper,
              border: C.line,
              padding: 12,
              [
                Select(
                  'Simulasi lokasi (uji coba)',
                  SimulationLocationMode.values.map((e) => e.label).toList(),
                  value: app.locator.locationService.simulationMode.label,
                  onChanged: (label) {
                    final mode = SimulationLocationMode.values
                        .firstWhere((e) => e.label == label);
                    app.locator.locationService.setSimulationMode(mode);
                    _recheck(schedule);
                  },
                ),
              ],
            ),
          gapFill,
          Btn(
            app.locationChecking ? 'Memeriksa lokasi...' : 'Verifikasi wajah',
            app.locationChecking ? null : () => _proceed(context, schedule),
            isLoading: app.locationChecking,
            icon: 'cam',
          ),
          TextLink(
            'Cek lokasi ulang',
            () => _recheck(schedule),
          ),
        ]);
      },
    );
  }
}

class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key});

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  FaceAttendanceViewModel? _vm;
  Timer? _countdownTimer;
  bool _navigated = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_vm == null) {
      final app = AppScope.of(context);
      final schedule = app.activeOrFirstClass;
      if (schedule != null && app.auth.isAuthenticated) {
        _vm = FaceAttendanceViewModel(
          schedule: schedule,
          authRepository: app.locator.authRepository,
          attendanceRepository: app.locator.attendanceRepository,
          locationService: app.locator.locationService,
          serverTimeService: app.locator.serverTimeService,
          faceDetectorService: app.locator.createFaceDetectorService(),
          faceRecognizerService: app.locator.faceRecognizerService,
        )
          ..addListener(_onVmChanged)
          ..initialize();
      }
    }
  }

  void _syncTimer(FaceAttendanceStage stage) {
    if (stage == FaceAttendanceStage.scanningLiveness &&
        !(_vm?.cameraUnavailable ?? true)) {
      _countdownTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else {
      _countdownTimer?.cancel();
      _countdownTimer = null;
    }
  }

  void _onVmChanged() {
    final vm = _vm;
    if (!mounted || vm == null || _navigated) return;
    _syncTimer(vm.stage);

    if (vm.stage == FaceAttendanceStage.success) {
      _navigated = true;
      _countdownTimer?.cancel();
      final app = AppScope.of(context);
      app.lastSubmittedRecord = vm.submittedRecord;
      app.lastSimilarityScore = vm.lastSimilarityScore;
      app.lastFailureMessage = null;
      app.loadStudentData();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) go(context, 'Berhasil');
      });
    } else if (vm.stage == FaceAttendanceStage.failed) {
      _navigated = true;
      _countdownTimer?.cancel();
      final app = AppScope.of(context);
      app.lastFailureMessage = vm.errorMessage;
      app.lastSimilarityScore = vm.lastSimilarityScore;
      if (vm.isLocationFailure) {
        app.lastLocationEvaluation = vm.locationEvaluation;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) go(context, 'GagalLokasi');
        });
      } else {
        if (app.remainingFaceAttempts > 0) {
          app.remainingFaceAttempts--;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) go(context, 'GagalWajah');
        });
      }
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _vm?.removeListener(_onVmChanged);
    _vm?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm;
    if (vm == null) {
      return Screen(title: 'Verifikasi wajah', back: 'Presensi', children: [
        const Expanded(
          child: Camera(
            'Kedipkan mata, lalu tengok kiri',
            'Gerakan 1 dari 2 · sisa 8 detik',
          ),
        ),
        Btn('Mempersiapkan sesi...', null, icon: 'check'),
      ]);
    }

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final isScanning = vm.stage == FaceAttendanceStage.scanningLiveness;
        final isBusy = vm.stage == FaceAttendanceStage.checkingPrerequisites ||
            vm.stage == FaceAttendanceStage.submitting;
        final stepNum =
            (vm.livenessCompleted + 1).clamp(1, vm.livenessTotal).toInt();
        final progressText = isScanning
            ? 'Gerakan $stepNum dari ${vm.livenessTotal} · sisa ${vm.remainingSeconds} detik'
            : vm.stage == FaceAttendanceStage.submitting
                ? 'Mencocokkan wajah dengan MobileFaceNet...'
                : 'Memverifikasi keamanan & token sesi...';
        final progressValue = vm.livenessTotal > 0
            ? vm.livenessCompleted / vm.livenessTotal
            : null;

        return Screen(title: 'Verifikasi wajah', back: 'Presensi', children: [
          Expanded(
            child: Camera(
              vm.statusMessage,
              progressText,
              ring: vm.warningMessage != null ? C.amber : C.green,
              controller: vm.cameraController,
              progressValue: progressValue,
              warning: vm.warningMessage,
              isBusy: isBusy,
            ),
          ),
          if (vm.isMockMode && isScanning) ...[
            if (vm.cameraUnavailable) ...[
              Btn(
                'Simulasi: wajah cocok',
                () => vm.simulateBiometricAttendanceForDemo(matchUser: true),
                icon: 'check',
              ),
              Btn.outline(
                'Simulasi: wajah tidak cocok',
                () => vm.simulateBiometricAttendanceForDemo(matchUser: false),
                border: C.orange,
                textColor: C.red,
              ),
            ] else ...[
              TextLink(
                'Uji coba: simulasi wajah cocok',
                () => vm.simulateBiometricAttendanceForDemo(matchUser: true),
                height: 36,
              ),
              TextLink(
                'Uji coba: simulasi wajah tidak cocok',
                () => vm.simulateBiometricAttendanceForDemo(matchUser: false),
                height: 36,
                color: C.red,
              ),
            ],
          ],
        ]);
      },
    );
  }
}

/// Ringkasan satu presensi, dipakai di layar Berhasil dan DetailRiwayat.
class AttendanceSummaryCard extends StatelessWidget {
  const AttendanceSummaryCard({super.key, this.record, this.similarityScore});
  final AttendanceRecord? record;
  final double? similarityScore;

  @override
  Widget build(BuildContext context) {
    final rec = record;
    final score = rec?.similarityScore ?? similarityScore;
    final scoreLabel = score != null
        ? 'Skor kecocokan ${(score * 100).toStringAsFixed(1)}%'
        : 'Terverifikasi';

    if (rec == null) {
      return const AppCard(
        divided: true,
        gap: 8,
        [
          InfoRow(
            'cal',
            'Pemrograman Mobile',
            sub: 'Menunggu data presensi',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
          ),
          InfoRow(
            'clock',
            '-',
            sub: '-',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
          ),
          InfoRow(
            'pin',
            'Area kampus',
            sub: '-',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
          ),
          InfoRow(
            'face',
            'Wajah cocok',
            sub: 'Terverifikasi',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
          ),
        ],
      );
    }

    return AppCard(
      divided: true,
      gap: 8,
      [
        InfoRow(
          'cal',
          rec.courseName,
          sub: AppFmt.fullDate(rec.recordedAt),
          iconColor: C.darkGreen,
          badgeBg: C.mintSoft,
        ),
        InfoRow(
          'clock',
          'Tercatat ${AppFmt.timeDot(rec.recordedAt)}',
          sub: rec.status.displayName,
          iconColor: C.darkGreen,
          badgeBg: C.mintSoft,
        ),
        InfoRow(
          'pin',
          rec.locationName,
          sub: rec.distanceMeters != null
              ? '${rec.distanceMeters!.toStringAsFixed(0)} m dari titik pusat'
              : rec.meetingLabel,
          iconColor: C.darkGreen,
          badgeBg: C.mintSoft,
        ),
        InfoRow(
          'face',
          rec.method.displayName,
          sub: scoreLabel,
          iconColor: C.darkGreen,
          badgeBg: C.mintSoft,
        ),
      ],
    );
  }
}

class SuccessScreen extends StatelessWidget {
  const SuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Screen(children: [
      gapFill,
      const Circle(
        'check',
        C.green,
        size: 112,
        iconColor: C.white,
        haloColor: C.mint,
      ),
      center('Presensi berhasil!', size: 24, color: C.ink, weight: bold),
      center('Kehadiranmu sudah terkirim ke server.'),
      AttendanceSummaryCard(
        record: app.lastSubmittedRecord,
        similarityScore: app.lastSimilarityScore,
      ),
      gapFill,
      Btn('Kembali ke Beranda', () => go(context, 'Beranda'), icon: 'home'),
      Btn.outline('Lihat riwayat', () => go(context, 'Riwayat'), icon: 'hist'),
    ]);
  }
}

class OutsideScreen extends StatelessWidget {
  const OutsideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final eval = app.lastLocationEvaluation;

    final String title;
    final String detail;
    if (eval == null) {
      title = 'Lokasi tidak memenuhi syarat';
      detail = app.lastFailureMessage ??
          'Pastikan GPS aktif dan berada di dalam area kampus.';
    } else {
      title = switch (eval.failureReason) {
        LocationFailureReason.mockLocationDetected => 'Fake GPS terdeteksi',
        LocationFailureReason.deviceCompromised => 'Perangkat tidak aman',
        LocationFailureReason.poorGpsAccuracy => 'Akurasi GPS belum memadai',
        LocationFailureReason.outsideCampusRadius || null =>
          'Kamu di luar area kampus',
      };
      detail = eval.failureReason == LocationFailureReason.outsideCampusRadius
          ? 'Jarakmu ${eval.distanceMeters.toStringAsFixed(0)} m. Presensi hanya bisa dalam radius ${eval.targetLocation.radiusMeters.toStringAsFixed(0)} m.'
          : eval.message;
    }

    return Screen(title: 'Presensi', back: 'Presensi', children: [
      CampusMap(
        inside: false,
        label: eval?.targetLocation.name ?? 'Area kampus',
      ),
      center(title, size: 20, color: C.red, weight: bold),
      center(detail),
      const NoticeBanner(
        'Pastikan GPS aktif dan akurat, matikan Fake GPS, lalu dekati gedung kuliah.',
        icon: 'pin',
        iconColor: C.red,
      ),
      gapFill,
      Btn('Cek lokasi lagi', () => go(context, 'Presensi'), icon: 'pin'),
      Btn.outline('Kembali ke Beranda', () => go(context, 'Beranda')),
    ]);
  }
}

class MismatchScreen extends StatelessWidget {
  const MismatchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final score = app.lastSimilarityScore;
    final msg = app.lastFailureMessage ??
        'Cari tempat lebih terang dan lepas penutup wajah.';
    final scoreLine = score != null
        ? ' (Skor ${(score * 100).toStringAsFixed(1)}%)'
        : '';

    return Screen(title: 'Verifikasi wajah', back: 'Presensi', children: [
      gapFill,
      const Circle(
        'x',
        C.badSoft,
        size: 112,
        iconColor: C.red,
        haloColor: C.amberSoft,
      ),
      center('Wajah belum cocok', size: 22, color: C.red, weight: bold),
      center('$msg$scoreLine'),
      NoticeBanner(
        app.remainingFaceAttempts > 0
            ? 'Sisa ${app.remainingFaceAttempts} percobaan sebelum verifikasi ulang.'
            : 'Pastikan pencahayaan cukup dan lakukan gerakan liveness dengan jelas.',
        icon: 'face',
        iconColor: C.red,
      ),
      gapFill,
      Btn('Coba lagi', () => go(context, 'VerifikasiWajah'), icon: 'cam'),
      Btn.outline('Kembali ke Beranda', () => go(context, 'Beranda')),
    ]);
  }
}
