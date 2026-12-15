import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../ui.dart';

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

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => Screen(children: [
        gapFill,
        const Circle('face', C.amber, size: 140),
        center('YUKHADIR!', size: 34, color: C.ink, weight: bold),
        center('Presensi kuliah dengan wajah'),
        gapFill,
        Btn('Mulai', () => go(context, 'Onboarding')),
      ]);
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

  // Belum ada backend: isian apa saja yang tidak kosong diterima.
  void _login() {
    if (_id.text.trim().isEmpty || _password.text.isEmpty) {
      toast(context, 'Isi NIM/NIDN dan kata sandi.');
      return;
    }
    go(context, 'Izin');
  }

  @override
  Widget build(BuildContext context) => Screen(children: [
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
        Btn('Masuk', _login),
        gapFill,
        TextLink('Contoh: masuk sebagai dosen',
            () => go(context, 'DosenKelas'),
            height: 32),
        TextLink('Contoh: HP tidak dikenali',
            () => go(context, 'DeviceDitolak'),
            height: 32),
      ]);
}

class PermissionScreen extends StatelessWidget {
  const PermissionScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Izin akses', back: 'Login', children: [
        const Circle('shield', C.mint, size: 120),
        h1('Izinkan dua akses ini', 22),
        const T('Tanpa keduanya presensi tidak bisa dilakukan.',
            color: C.muted),
        const AppCard([
          InfoRow('cam', 'Kamera',
              sub: 'Untuk memindai wajah', trailing: Pill('Wajib', C.yellow))
        ]),
        const AppCard([
          InfoRow('pin', 'Lokasi akurat',
              sub: 'Dicek hanya saat presensi',
              trailing: Pill('Wajib', C.yellow))
        ]),
        gapFill,
        Btn('Izinkan akses', () => go(context, 'PanduanWajah')),
      ]);
}

class FaceGuideScreen extends StatefulWidget {
  const FaceGuideScreen({super.key});

  @override
  State<FaceGuideScreen> createState() => _FaceGuideScreenState();
}

class _FaceGuideScreenState extends State<FaceGuideScreen> {
  bool _agree = false;

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Daftar wajah', back: 'Izin', children: [
        const Circle('face', C.yellow, size: 120),
        h1('Siapkan wajahmu', 22),
        const AppCard([
          InfoRow('check', 'Cari tempat yang terang', iconColor: C.darkGreen),
          InfoRow('check', 'Lepas masker dan kacamata gelap',
              iconColor: C.darkGreen),
          InfoRow('check', 'Pegang ponsel sejajar wajah',
              iconColor: C.darkGreen),
        ], gap: 2),
        AppCard(color: C.mint, border: C.mint, [
          const T(
              'Data wajah dipakai hanya untuk presensi. Kamu bisa minta dihapus lewat bagian akademik.',
              size: 13),
          InkWell(
            onTap: () => setState(() => _agree = !_agree),
            child: Row(children: [
              Checkbox(
                  value: _agree,
                  onChanged: (v) => setState(() => _agree = v!)),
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

class FaceScanScreen extends StatefulWidget {
  const FaceScanScreen({super.key});

  @override
  State<FaceScanScreen> createState() => _FaceScanScreenState();
}

class _FaceScanScreenState extends State<FaceScanScreen> {
  static const _steps = [
    'Hadap lurus ke depan',
    'Tengok sedikit ke kiri',
    'Tengok sedikit ke kanan',
  ];
  int _step = 0;

  // Hanya mengambil foto. Deteksi dan embedding wajah dikerjakan backend.
  Future<void> _capture() async {
    try {
      final photo = await ImagePicker().pickImage(
          source: ImageSource.camera,
          preferredCameraDevice: CameraDevice.front,
          imageQuality: 70);
      if (photo == null || !mounted) return;
      if (_step < _steps.length - 1) {
        setState(() => _step++);
      } else {
        go(context, 'WajahTerdaftar');
      }
    } catch (_) {
      if (mounted) toast(context, 'Kamera tidak bisa dibuka.');
    }
  }

  @override
  Widget build(BuildContext context) =>
      Screen(title: 'Pendaftaran wajah', back: 'PanduanWajah', children: [
        Expanded(
          child: Camera(
              _steps[_step], 'Langkah ${_step + 1} dari 3: depan, kiri, kanan',
              ring: C.amber),
        ),
        Btn('Ambil foto', _capture, icon: 'cam'),
      ]);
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
        Btn('Ke Beranda', () => go(context, 'Beranda')),
      ]);
}

class DeviceRejectedScreen extends StatelessWidget {
  const DeviceRejectedScreen({super.key});

  @override
  Widget build(BuildContext context) => Screen(children: [
        gapFill,
        const Circle('lock', C.yellow, size: 120, iconColor: C.red),
        center('Perangkat tidak cocok',
            size: 22, color: C.red, weight: bold),
        center(
            'Akun mahasiswa hanya bisa dipakai di 1 HP aktif, dan 1 HP untuk 1 mahasiswa.'),
        const AppCard(color: C.yellow, border: C.yellow, [
          T('Kode: DEVICE_MISMATCH. Ganti HP? Minta reset ke bagian akademik.',
              size: 13),
        ]),
        gapFill,
        Btn('Kembali ke Login', () => go(context, 'Login')),
      ]);
}
