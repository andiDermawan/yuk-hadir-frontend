import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../app/app_state.dart';
import '../domain/models/user.dart';
import '../ui.dart';
import '../view_models/face_enrollment_view_model.dart';

final Map<String, WidgetBuilder> onboardingScreens = {
  'Main': (_) => const SplashScreen(),
  'Onboarding': (_) => const OnboardingScreen(),
  'Login': (_) => const LoginScreen(),
  'Izin': (_) => const PermissionScreen(),
  'PanduanWajah': (_) => const FaceGuideScreen(),
  'PindaiWajah': (_) => const FaceScanScreen(),
  'WajahTerdaftar': (_) => const FaceDoneScreen(),
  'DeviceDitolak': (_) => const DeviceRejectedScreen(),
};

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) AppScope.of(context).auth.initialize();
      });
    }
  }

  Future<void> _start() async {
    final app = AppScope.of(context);
    if (app.auth.isInitializing) {
      await app.auth.initialize();
    }
    if (!mounted) return;
    final user = app.auth.currentUser;
    if (user == null) {
      go(context, 'Onboarding');
      return;
    }
    if (user.role == UserRole.dosen) {
      await app.loadLecturerData();
      if (mounted) go(context, 'DosenKelas');
    } else if (!user.hasFaceProfile) {
      go(context, 'PanduanWajah');
    } else {
      await app.loadStudentData();
      if (mounted) go(context, 'Beranda');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.auth,
      builder: (context, _) => Screen(children: [
        gapFill,
        const Circle('face', C.amber, size: 140),
        center('YUKHADIR!', size: 34, color: C.ink, weight: bold),
        center('Presensi kuliah dengan wajah'),
        gapFill,
        Btn(app.auth.isInitializing ? 'Menyiapkan...' : 'Mulai',
            app.auth.isInitializing ? null : _start),
      ]),
    );
  }
}

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) => Screen(children: [
        Align(
          alignment: Alignment.centerRight,
          child: SizedBox(
              width: 64,
              child: TextLink('Lewati', () => go(context, 'Login'), size: 14)),
        ),
        const Circle('cal', C.mint, size: 160),
        h1('Hadir tanpa antre tanda tangan'),
        const T('Tiga langkah, lalu kehadiranmu tercatat.', color: C.muted),
        const AppCard([
          InfoRow('face', 'Daftarkan wajah', sub: 'Cukup sekali di awal')
        ]),
        const AppCard([
          InfoRow('pin', 'Datang ke kampus', sub: 'Lokasi dicek lewat GPS')
        ]),
        const AppCard([
          InfoRow('check', 'Presensi', sub: 'Saat jadwal kuliah berlangsung')
        ]),
        gapFill,
        Btn('Lanjut', () => go(context, 'Login')),
      ]);
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _id = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _id.dispose();
    _password.dispose();
    super.dispose();
  }

  void _fillDemo(String id, String pass) {
    _id.text = id;
    _password.text = pass;
  }

  Future<void> _login() async {
    final app = AppScope.of(context);
    final ok = await app.auth.login(
      identifier: _id.text,
      password: _password.text,
    );
    if (!mounted) return;
    if (!ok) {
      if (app.auth.errorCode == 'DEVICE_MISMATCH') {
        app.deviceRejectedMessage = app.auth.errorMessage;
        go(context, 'DeviceDitolak');
      } else {
        toast(context, app.auth.errorMessage ?? 'Gagal masuk.');
      }
      return;
    }

    final user = app.auth.currentUser;
    if (user == null) return;
    if (user.role == UserRole.dosen) {
      await app.loadLecturerData();
      if (mounted) go(context, 'DosenKelas');
    } else if (!user.hasFaceProfile) {
      go(context, 'Izin');
    } else {
      await app.loadStudentData();
      if (mounted) go(context, 'Beranda');
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return ListenableBuilder(
      listenable: app.auth,
      builder: (context, _) => Screen(children: [
        gapFill,
        const Circle('face', C.amber, size: 88),
        center('YUKHADIR!', size: 26, color: C.ink, weight: bold),
        h1('Masuk akun', 20),
        Field('NIM / NIDN', 'NIM mahasiswa atau NIDN dosen',
            controller: _id),
        Field('Kata sandi', 'Masukkan kata sandi',
            controller: _password, password: true),
        const T('Lupa kata sandi? Hubungi bagian akademik.',
            size: 13, color: C.muted),
        Btn(app.auth.isLoading ? 'Memproses...' : 'Masuk',
            app.auth.isLoading ? null : _login),
        if (app.auth.isMockMode) ...[
          const SizedBox(height: 4),
          AppCard(color: C.mint, border: C.line, padding: 10, gap: 4, [
            const T('Akun uji coba (mode demo)', size: 12, weight: bold),
            InfoRow('user', 'Budi Santoso (Daftar wajah)',
                sub: '220101001 · mahasiswa123',
                trailing: const Pill('Isi', C.yellow),
                onTap: () => _fillDemo('220101001', 'mahasiswa123')),
            InfoRow('face', 'Siti Rahma (Siap presensi)',
                sub: '220101002 · mahasiswa123',
                trailing: const Pill('Isi', C.yellow),
                onTap: () => _fillDemo('220101002', 'mahasiswa123')),
            InfoRow('cal', 'Dr. Hendra (Dosen)',
                sub: '0412088901 · dosen123',
                trailing: const Pill('Isi', C.yellow),
                onTap: () => _fillDemo('0412088901', 'dosen123')),
          ]),
          TextLink('Reset ikatan perangkat demo', () {
            app.auth.resetDemoBindings();
            toast(context, app.auth.infoMessage ?? 'Ikatan perangkat direset.');
          }, height: 32),
        ],
        gapFill,
        TextLink('Contoh: HP tidak dikenali', () {
          app.deviceRejectedMessage = null;
          go(context, 'DeviceDitolak');
        }, height: 32),
      ]),
    );
  }
}

class PermissionScreen extends StatefulWidget {
  const PermissionScreen({super.key});

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  bool _cameraGranted = false;
  bool _locationGranted = false;
  bool _requesting = false;

  @override
  void initState() {
    super.initState();
    _checkStatuses();
  }

  Future<void> _checkStatuses() async {
    if (!(Platform.isAndroid || Platform.isIOS)) {
      if (mounted) {
        setState(() {
          _cameraGranted = true;
          _locationGranted = true;
        });
      }
      return;
    }
    try {
      final cam = await Permission.camera.status;
      final loc = await Permission.locationWhenInUse.status;
      if (!mounted) return;
      setState(() {
        _cameraGranted = cam.isGranted;
        _locationGranted = loc.isGranted;
      });
    } on MissingPluginException {
      // Lingkungan test / desktop non-mobile.
    } catch (_) {}
  }

  Future<void> _requestPermissions() async {
    setState(() => _requesting = true);
    var camGranted = true;
    var locGranted = true;
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        final results = await [
          Permission.camera,
          Permission.locationWhenInUse,
        ].request();
        camGranted = results[Permission.camera]?.isGranted ?? false;
        locGranted = results[Permission.locationWhenInUse]?.isGranted ?? false;
      } on MissingPluginException {
        camGranted = true;
        locGranted = true;
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _cameraGranted = camGranted;
      _locationGranted = locGranted;
      _requesting = false;
    });

    final user = AppScope.of(context).auth.currentUser;
    if (!camGranted || !locGranted) {
      toast(context,
          'Izin kamera dan lokasi dibutuhkan saat pemindaian berlangsung.');
    }
    if (user != null && user.hasFaceProfile) {
      go(context, 'Beranda');
    } else {
      go(context, 'PanduanWajah');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).auth.currentUser;
    final backRoute = (user != null && user.hasFaceProfile) ? 'Pengaturan' : 'Login';
    return Screen(title: 'Izin akses', back: backRoute, children: [
      const Circle('shield', C.mint, size: 120),
      h1('Izinkan dua akses ini', 22),
      const T('Tanpa keduanya presensi tidak bisa dilakukan.', color: C.muted),
      AppCard([
        InfoRow('cam', 'Kamera',
            sub: 'Untuk memindai wajah',
            trailing: Pill(
                _cameraGranted ? 'Diizinkan' : 'Wajib',
                _cameraGranted ? C.mint : C.yellow))
      ]),
      AppCard([
        InfoRow('pin', 'Lokasi akurat',
            sub: 'Dicek hanya saat presensi',
            trailing: Pill(
                _locationGranted ? 'Diizinkan' : 'Wajib',
                _locationGranted ? C.mint : C.yellow))
      ]),
      gapFill,
      Btn(_requesting ? 'Meminta izin...' : 'Izinkan akses',
          _requesting ? null : _requestPermissions),
    ]);
  }
}

class FaceGuideScreen extends StatefulWidget {
  const FaceGuideScreen({super.key});

  @override
  State<FaceGuideScreen> createState() => _FaceGuideScreenState();
}

class _FaceGuideScreenState extends State<FaceGuideScreen> {
  bool _agree = false;

  @override
  Widget build(BuildContext context) {
    final user = AppScope.of(context).auth.currentUser;
    final backRoute = (user != null && user.hasFaceProfile) ? 'Profil' : 'Izin';
    return Screen(title: 'Daftar wajah', back: backRoute, children: [
      const Circle('face', C.yellow, size: 120),
      h1('Siapkan wajahmu', 22),
      const AppCard([
        InfoRow('check', 'Cari tempat yang terang', iconColor: C.darkGreen),
        InfoRow('check', 'Lepas masker dan kacamata gelap',
            iconColor: C.darkGreen),
        InfoRow('check', 'Pegang ponsel sejajar wajah',
            iconColor: C.darkGreen),
      ], gap: 2),
      if (user != null && user.faceIsLocked)
        const AppCard(color: C.yellow, border: C.yellow, [
          T('Profil wajah saat ini sudah terkunci di server. Pendaftaran ulang memerlukan reset dari bagian akademik.',
              size: 13),
        ]),
      AppCard(color: C.mint, border: C.mint, [
        const T(
            'Data wajah dipakai hanya untuk presensi. Kamu bisa minta dihapus lewat bagian akademik.',
            size: 13),
        InkWell(
          onTap: () => setState(() => _agree = !_agree),
          child: Row(children: [
            Checkbox(
                value: _agree, onChanged: (v) => setState(() => _agree = v!)),
            const Expanded(
                child: T('Saya setuju data wajah disimpan', weight: semi)),
          ]),
        ),
      ]),
      gapFill,
      Btn('Mulai pindai', icon: 'cam', () {
        if (_agree) {
          go(context, 'PindaiWajah');
        } else {
          toast(context, 'Centang persetujuan dulu.');
        }
      }),
    ]);
  }
}

class FaceScanScreen extends StatefulWidget {
  const FaceScanScreen({super.key});

  @override
  State<FaceScanScreen> createState() => _FaceScanScreenState();
}

class _FaceScanScreenState extends State<FaceScanScreen> {
  FaceEnrollmentViewModel? _vm;
  bool _navigated = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_vm == null) {
      final app = AppScope.of(context);
      _vm = FaceEnrollmentViewModel(
        authRepository: app.locator.authRepository,
        faceDetectorService: app.locator.createFaceDetectorService(),
        faceRecognizerService: app.locator.faceRecognizerService,
      )
        ..addListener(_onVmChanged);
      if (app.auth.isAuthenticated) {
        _vm!.initialize();
      }
    }
  }

  void _onVmChanged() {
    final vm = _vm;
    if (!mounted || vm == null || _navigated) return;
    if (vm.stage == EnrollmentStage.completed) {
      _navigated = true;
      final app = AppScope.of(context);
      app.auth.notifyUserUpdated();
      app.loadStudentData();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) go(context, 'WajahTerdaftar');
      });
    }
  }

  @override
  void dispose() {
    _vm?.removeListener(_onVmChanged);
    _vm?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm;
    if (vm == null || !AppScope.of(context).auth.isAuthenticated) {
      return Screen(title: 'Pendaftaran wajah', back: 'PanduanWajah', children: [
        const Expanded(
          child: Camera(
            'Hadap lurus ke depan',
            'Langkah 1 dari 3: depan, kiri, kanan',
            ring: C.amber,
          ),
        ),
        Btn('Menunggu kamera...', null, icon: 'cam'),
      ]);
    }

    return ListenableBuilder(
      listenable: vm,
      builder: (context, _) {
        final isUploading = vm.stage == EnrollmentStage.uploading;
        final isError = vm.stage == EnrollmentStage.error;
        final poseProgress = vm.stabilityProgress > 0
            ? vm.stabilityProgress
            : vm.capturedSampleCount / vm.poses.length;

        return Screen(title: 'Pendaftaran wajah', back: 'PanduanWajah', children: [
          Expanded(
            child: Camera(
              vm.guidanceMessage,
              '${vm.currentPose.title} · Sampel ${vm.capturedSampleCount}/${vm.poses.length}',
              ring: vm.stabilityProgress > 0 ? C.green : C.amber,
              controller: vm.cameraController,
              progressValue: poseProgress,
              warning: vm.cameraUnavailable ? vm.errorMessage : null,
              isBusy: isUploading,
            ),
          ),
          if (isError) ...[
            AppCard(color: C.yellow, border: C.yellow, [
              T(vm.errorMessage ?? 'Pendaftaran wajah gagal.', size: 13),
            ]),
            Btn('Coba lagi', () => vm.initialize(), icon: 'cam'),
          ] else if (vm.isMockMode && vm.stage == EnrollmentStage.scanning) ...[
            if (vm.cameraUnavailable)
              Btn(
                'Uji coba: rekam sampel ${vm.capturedSampleCount + 1}/3',
                () => vm.captureSimulatedSampleForDemo(),
                icon: 'cam',
              )
            else
              TextLink(
                'Uji coba tanpa wajah: rekam sampel ${vm.capturedSampleCount + 1}/3',
                () => vm.captureSimulatedSampleForDemo(),
              ),
          ],
        ]);
      },
    );
  }
}

class FaceDoneScreen extends StatelessWidget {
  const FaceDoneScreen({super.key});

  @override
  Widget build(BuildContext context) => Screen(children: [
        gapFill,
        const Circle('check', C.green, size: 140),
        center('Wajah berhasil didaftarkan',
            size: 22, color: C.ink, weight: bold),
        center('Data referensi tersimpan. Sekarang kamu bisa presensi.'),
        gapFill,
        Btn('Ke Beranda', () async {
          final app = AppScope.of(context);
          await app.loadStudentData();
          if (context.mounted) go(context, 'Beranda');
        }),
      ]);
}

class DeviceRejectedScreen extends StatelessWidget {
  const DeviceRejectedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final detail = app.deviceRejectedMessage ??
        'Kode: DEVICE_MISMATCH. Ganti HP? Minta reset ke bagian akademik.';
    return Screen(children: [
      gapFill,
      const Circle('lock', C.yellow, size: 120, iconColor: C.red),
      center('Perangkat tidak cocok', size: 22, color: C.red, weight: bold),
      center(
          'Akun mahasiswa hanya bisa dipakai di 1 HP aktif, dan 1 HP untuk 1 mahasiswa.'),
      AppCard(color: C.yellow, border: C.yellow, [
        T(detail, size: 13),
      ]),
      gapFill,
      if (app.auth.isMockMode)
        TextLink('Reset ikatan perangkat (uji coba)', () {
          app.auth.resetDemoBindings();
          toast(context, app.auth.infoMessage ?? 'Ikatan perangkat direset.');
          go(context, 'Login');
        }),
      Btn('Kembali ke Login', () => go(context, 'Login')),
    ]);
  }
}
