import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuk_hadir/app/app_state.dart';
import 'package:yuk_hadir/app/service_locator.dart';
import 'package:yuk_hadir/main.dart';
import 'package:yuk_hadir/nav.dart';
import 'package:yuk_hadir/theme.dart';

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    routeStack.clear();
    AppState.setInstance(
      AppState(locator: ServiceLocator.create(forTesting: true)),
    );
  });

  tearDown(() {
    AppState.setInstance(null);
  });

  testWidgets('splash, onboarding, lalu login', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      YukHadirApp(
        locator: ServiceLocator.create(useMockApi: true, forTesting: true),
      ),
    );
    await tester.pumpAndSettle();

    await tapText(tester, 'Mulai');
    await tapText(tester, 'Lanjut');
    expect(find.text('Masuk'), findsOneWidget);
  });

  // Setiap halaman harus tampil tanpa error di layar kecil.
  for (final entry in screens.entries) {
    testWidgets('halaman ${entry.key} tampil', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(theme: buildTheme(), home: Builder(builder: entry.value)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('alur end-to-end enrollment, presensi wajah, dan device binding',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final locator = ServiceLocator.create(useMockApi: true, forTesting: true);
    await tester.pumpWidget(YukHadirApp(locator: locator));
    await tester.pumpAndSettle();

    await tapText(tester, 'Mulai');
    await tapText(tester, 'Lewati');

    // Isi akun demo Budi (belum daftar wajah).
    await tapText(tester, 'Budi Santoso (Daftar wajah)');
    await tapText(tester, 'Masuk');

    // Izin akses -> PanduanWajah.
    expect(find.text('Izin akses'), findsOneWidget);
    await tapText(tester, 'Izinkan akses');

    // Centang persetujuan & masuk ke PindaiWajah.
    expect(find.text('Daftar wajah'), findsOneWidget);
    await tapText(tester, 'Saya setuju data wajah disimpan');
    await tapText(tester, 'Mulai pindai');

    // Rekam 3 sampel sudut wajah (mode demo).
    await tapText(tester, 'Uji coba: rekam sampel 1/3');
    await tapText(tester, 'Uji coba: rekam sampel 2/3');
    await tapText(tester, 'Uji coba: rekam sampel 3/3');

    expect(find.text('Wajah berhasil didaftarkan'), findsOneWidget);
    await tapText(tester, 'Ke Beranda');

    // Beranda -> Presensi -> VerifikasiWajah.
    expect(find.text('Halo, Budi Santoso'), findsOneWidget);
    await tapText(tester, 'Presensi sekarang');

    expect(find.text('Di dalam radius kampus'), findsOneWidget);
    await tapText(tester, 'Verifikasi wajah');

    // Simulasi liveness + MobileFaceNet cocok.
    await tapText(tester, 'Simulasi: wajah cocok');

    expect(find.text('Presensi berhasil!'), findsOneWidget);

    // Kembali ke Beranda lalu Keluar untuk menguji Device Binding.
    await tapText(tester, 'Kembali ke Beranda');
    await tapText(tester, 'Profil');
    await tapText(tester, 'Pengaturan');
    await tapText(tester, 'Keluar');

    // Login dengan akun mahasiswa lain (Siti) pada perangkat terikat Budi.
    await tapText(tester, 'Siti Rahma (Siap presensi)');
    await tapText(tester, 'Masuk');

    expect(find.text('Perangkat tidak cocok'), findsOneWidget);
  });
}
