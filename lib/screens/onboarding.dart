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
        const Circle(
          'face',
          C.amber,
          size: 124,
          haloColor: C.amberSoft,
        ),
        const SizedBox(height: 4),
        center('YUKHADIR!', size: 32, color: C.ink, weight: bold),
        center('Presensi kuliah dengan wajah', size: 15, color: C.muted),
        const Center(
          child: Pill(
            'Biometrik & GPS Aman',
            C.mintSoft,
            null,
            C.darkGreen,
          ),
        ),
        gapFill,
        Btn(
          app.auth.isInitializing ? 'Menyiapkan...' : 'Mulai',
          app.auth.isInitializing ? null : _start,
          isLoading: app.auth.isInitializing,
          icon: app.auth.isInitializing ? null : 'next',
        ),
      ]),
    );
  }
}

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) => Screen(children: [
        Row(
          children: [
            const Pill('3 Langkah Mudah', C.mintSoft, null, C.darkGreen),
            const Spacer(),
            TextLink('Lewati', () => go(context, 'Login'), size: 14),
          ],
        ),
        const Circle(
          'cal',
          C.mint,
          size: 132,
          iconColor: C.darkGreen,
          haloColor: C.mintSoft,
        ),
        h1('Hadir tanpa antre tanda tangan'),
        const T('Tiga langkah, lalu kehadiranmu tercatat.', color: C.muted),
        const AppCard(
          divided: true,
          padding: 14,
          gap: 10,
          [
            InfoRow(
              'face',
              'Daftarkan wajah',
              sub: 'Cukup sekali di awal',
              iconColor: C.darkGreen,
              badgeBg: C.mintSoft,
              trailing: Pill('1', C.amberSoft, null, C.ink),
            ),
            InfoRow(
              'pin',
              'Datang ke kampus',
              sub: 'Lokasi dicek lewat GPS',
              iconColor: C.darkGreen,
              badgeBg: C.mintSoft,
              trailing: Pill('2', C.amberSoft, null, C.ink),
            ),
            InfoRow(
              'check',
              'Presensi',
              sub: 'Saat jadwal kuliah berlangsung',
              iconColor: C.darkGreen,
              badgeBg: C.mintSoft,
              trailing: Pill('3', C.amberSoft, null, C.ink),
            ),
          ],
        ),
        gapFill,
        Btn('Lanjut', () => go(context, 'Login'), icon: 'next'),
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
      builder: (context, _) => Screen(gap: 14, children: [
        const SizedBox(height: 6),
        const Circle('face', C.amber, size: 76, haloColor: C.amberSoft),
        center('YUKHADIR!', size: 24, color: C.ink, weight: bold),
        AppCard(
          padding: 16,
          gap: 12,
          [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                h1('Masuk akun', 20),
                const SizedBox(height: 2),
                const T(
                  'Gunakan NIM mahasiswa atau NIDN dosen.',
                  size: 13,
                  color: C.muted,
                ),
              ],
            ),
            Field(
              'NIM / NIDN',
              'NIM mahasiswa atau NIDN dosen',
              controller: _id,
              prefixIcon: 'user',
              textInputAction: TextInputAction.next,
            ),
            Field(
              'Kata sandi',
              'Masukkan kata sandi',
              controller: _password,
              password: true,
              prefixIcon: 'lock',
              textInputAction: TextInputAction.done,
              onSubmitted: (_) {
                if (!app.auth.isLoading) _login();
              },
            ),
            const T(
              'Lupa kata sandi? Hubungi bagian akademik.',
              size: 12.5,
              color: C.muted,
            ),
            Btn(
              app.auth.isLoading ? 'Memproses...' : 'Masuk',
              app.auth.isLoading ? null : _login,
              isLoading: app.auth.isLoading,
            ),
          ],
        ),
        if (app.auth.isMockMode) ...[
          AppCard(
            color: C.mintSoft,
            border: C.mint,
            padding: 12,
            gap: 6,
            divided: true,
            [
              const Row(
                children: [
                  Expanded(
                    child: T('Akun uji coba (mode demo)', size: 12.5, weight: bold),
                  ),
                  Pill('Ketuk untuk isi', C.mint, null, C.darkGreen),
                ],
              ),
              InfoRow(
                'user',
                'Budi Santoso (Daftar wajah)',
                sub: '220101001 · mahasiswa123',
                badgeBg: C.white,
                trailing: const Pill('Isi', C.yellow),
                onTap: () => _fillDemo('220101001', 'mahasiswa123'),
              ),
              InfoRow(
                'face',
                'Siti Rahma (Siap presensi)',
                sub: '220101002 · mahasiswa123',
                badgeBg: C.white,
                trailing: const Pill('Isi', C.yellow),
                onTap: () => _fillDemo('220101002', 'mahasiswa123'),
              ),
              InfoRow(
                'cal',
                'Dr. Hendra (Dosen)',
                sub: '0412088901 · dosen123',
                badgeBg: C.white,
                trailing: const Pill('Isi', C.yellow),
                onTap: () => _fillDemo('0412088901', 'dosen123'),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: TextLink(
                  'Reset ikatan perangkat demo',
                  () {
                    app.auth.resetDemoBindings();
                    toast(
                      context,
                      app.auth.infoMessage ?? 'Ikatan perangkat direset.',
                    );
                  },
                  size: 12,
                  height: 36,
                ),
              ),
            ],
          ),
        ],
        TextLink(
          'Contoh: HP tidak dikenali',
          () {
            app.deviceRejectedMessage = null;
            go(context, 'DeviceDitolak');
          },
          size: 12.5,
          height: 36,
          color: C.muted,
        ),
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
      toast(
        context,
        'Izin kamera dan lokasi dibutuhkan saat pemindaian berlangsung.',
      );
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
    final backRoute =
        (user != null && user.hasFaceProfile) ? 'Pengaturan' : 'Login';
    return Screen(title: 'Izin akses', back: backRoute, children: [
      const Circle(
        'shield',
        C.mint,
        size: 104,
        iconColor: C.darkGreen,
        haloColor: C.mintSoft,
      ),
      h1('Izinkan dua akses ini', 22),
      const T('Tanpa keduanya presensi tidak bisa dilakukan.', color: C.muted),
      AppCard(
        divided: true,
        gap: 8,
        [
          InfoRow(
            'cam',
            'Kamera',
            sub: 'Untuk memindai wajah',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
            trailing: Pill(
              _cameraGranted ? 'Diizinkan' : 'Wajib',
              _cameraGranted ? C.mint : C.amberSoft,
              null,
              C.ink,
              _cameraGranted ? C.darkGreen : C.amber,
            ),
          ),
          InfoRow(
            'pin',
            'Lokasi akurat',
            sub: 'Dicek hanya saat presensi',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
            trailing: Pill(
              _locationGranted ? 'Diizinkan' : 'Wajib',
              _locationGranted ? C.mint : C.amberSoft,
              null,
              C.ink,
              _locationGranted ? C.darkGreen : C.amber,
            ),
          ),
        ],
      ),
      const NoticeBanner(
        'Kamera & GPS tidak direkam di latar belakang dan hanya aktif saat kamu melakukan presensi.',
        icon: 'lock',
        color: C.mintSoft,
        border: C.mint,
        iconColor: C.darkGreen,
      ),
      gapFill,
      Btn(
        _requesting ? 'Meminta izin...' : 'Izinkan akses',
        _requesting ? null : _requestPermissions,
        isLoading: _requesting,
        icon: 'shield',
      ),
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
      const Circle('face', C.yellow, size: 104, haloColor: C.amberSoft),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          h1('Siapkan wajahmu', 22),
          const SizedBox(height: 2),
          const T(
            'Ikuti tiga panduan singkat berikut agar pendaftaran cepat selesai.',
            size: 13,
            color: C.muted,
          ),
        ],
      ),
      const AppCard(
        divided: true,
        gap: 6,
        [
          InfoRow(
            'check',
            'Cari tempat yang terang',
            sub: 'Hindari membelakangi cahaya langsung',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
          ),
          InfoRow(
            'check',
            'Lepas masker dan kacamata gelap',
            sub: 'Pastikan seluruh wajah terlihat jelas',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
          ),
          InfoRow(
            'check',
            'Pegang ponsel sejajar wajah',
            sub: 'Ikuti arahan depan, kiri, lalu kanan',
            iconColor: C.darkGreen,
            badgeBg: C.mintSoft,
          ),
        ],
      ),
      if (user != null && user.faceIsLocked)
        const NoticeBanner(
          'Profil wajah saat ini sudah terkunci di server. Pendaftaran ulang memerlukan reset dari bagian akademik.',
          icon: 'lock',
        ),
      AppCard(
        color: _agree ? C.mintSoft : C.white,
        border: _agree ? C.green : C.line,
        gap: 8,
        onTap: () => setState(() => _agree = !_agree),
        [
          const T(
            'Data wajah dipakai hanya untuk presensi. Kamu bisa minta dihapus lewat bagian akademik.',
            size: 13,
            color: C.muted,
          ),
          Row(
            children: [
              Checkbox(
                value: _agree,
                onChanged: (v) => setState(() => _agree = v ?? false),
              ),
              const Expanded(
                child: T('Saya setuju data wajah disimpan', weight: semi),
              ),
            ],
          ),
        ],
      ),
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
      )..addListener(_onVmChanged);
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
            NoticeBanner(
              vm.errorMessage ?? 'Pendaftaran wajah gagal.',
              icon: 'info',
              color: C.badSoft,
              border: C.bad,
              iconColor: C.red,
            ),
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
        const Circle(
          'check',
          C.green,
          size: 120,
          iconColor: C.white,
          haloColor: C.mint,
        ),
        center(
          'Wajah berhasil didaftarkan',
          size: 22,
          color: C.ink,
          weight: bold,
        ),
        center('Data referensi tersimpan. Sekarang kamu bisa presensi.'),
        const NoticeBanner(
          'Profil wajahmu tersimpan aman dan siap dipakai di setiap sesi perkuliahan.',
          icon: 'shield',
          color: C.mintSoft,
          border: C.mint,
          iconColor: C.darkGreen,
        ),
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
      const Circle(
        'lock',
        C.badSoft,
        size: 112,
        iconColor: C.red,
        haloColor: C.amberSoft,
      ),
      center('Perangkat tidak cocok', size: 22, color: C.red, weight: bold),
      center(
        'Akun mahasiswa hanya bisa dipakai di 1 HP aktif, dan 1 HP untuk 1 mahasiswa.',
      ),
      NoticeBanner(
        detail,
        icon: 'shield',
        color: C.amberSoft,
        border: C.yellow,
        iconColor: C.red,
      ),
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
