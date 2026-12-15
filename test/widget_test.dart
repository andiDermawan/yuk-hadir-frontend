import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuk_hadir/app/app_state.dart';
import 'package:yuk_hadir/app/service_locator.dart';
import 'package:yuk_hadir/data/services/server_time_service.dart';
import 'package:yuk_hadir/main.dart';
import 'package:yuk_hadir/nav.dart';
import 'package:yuk_hadir/theme.dart';

import 'helpers/fake_api_service.dart';
import 'helpers/fake_location_service.dart';

ServiceLocator _createTestLocator() {
  return ServiceLocator.create(
    forTesting: true,
    apiService: MockApiService(serverTimeService: ServerTimeService()),
    locationService: FakeLocationService(),
  );
}

Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> loginWithCredentials(
  WidgetTester tester,
  String identifier,
  String password,
) async {
  final fields = find.byType(TextField);
  await tester.enterText(fields.at(0), identifier);
  await tester.enterText(fields.at(1), password);
  await tester.pumpAndSettle();
  await tapText(tester, 'Masuk');
}

void main() {
  setUp(() {
    routeStack.clear();
    AppState.setInstance(AppState(locator: _createTestLocator()));
  });

  tearDown(() {
    AppState.setInstance(null);
  });

  testWidgets('splash, onboarding, dan login bebas komponen dummy/uji coba', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(YukHadirApp(locator: _createTestLocator()));
    await tester.pumpAndSettle();

    await tapText(tester, 'Mulai');
    await tapText(tester, 'Lanjut');
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Akun uji coba (mode demo)'), findsNothing);
    expect(find.text('Reset ikatan perangkat demo'), findsNothing);
    expect(find.text('Contoh: HP tidak dikenali'), findsNothing);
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

  testWidgets('alur onboarding daftar wajah bebas tombol simulasi', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Mahasiswa belum daftar wajah (Budi) -> Izin -> PanduanWajah -> PindaiWajah.
    await tester.pumpWidget(YukHadirApp(locator: _createTestLocator()));
    await tester.pumpAndSettle();

    await tapText(tester, 'Mulai');
    await tapText(tester, 'Lewati');

    await loginWithCredentials(tester, '220101001', 'mahasiswa123');
    expect(find.text('Izin akses'), findsOneWidget);
    await tapText(tester, 'Lanjutkan');

    expect(find.text('Daftar wajah'), findsOneWidget);
    await tapText(tester, 'Saya setuju data wajah disimpan');
    await tapText(tester, 'Mulai pindai');

    expect(find.text('Pendaftaran wajah'), findsOneWidget);
    expect(find.textContaining('Uji coba'), findsNothing);
  });

  testWidgets('alur presensi GPS bebas simulasi lokasi', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(YukHadirApp(locator: _createTestLocator()));
    await tester.pumpAndSettle();

    await tapText(tester, 'Mulai');
    await tapText(tester, 'Lewati');

    await loginWithCredentials(tester, '220101002', 'mahasiswa123');
    expect(find.text('Halo, Siti Rahma'), findsOneWidget);
    expect(find.text('Simulasi lokasi (uji coba)'), findsNothing);

    await tapText(tester, 'Presensi sekarang');
    expect(find.text('Di dalam radius kampus'), findsOneWidget);
    expect(find.text('Simulasi lokasi (uji coba)'), findsNothing);
  });

  testWidgets('alur pengaturan, logout, dan device binding', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(YukHadirApp(locator: _createTestLocator()));
    await tester.pumpAndSettle();

    await tapText(tester, 'Mulai');
    await tapText(tester, 'Lewati');

    await loginWithCredentials(tester, '220101002', 'mahasiswa123');
    expect(find.text('Halo, Siti Rahma'), findsOneWidget);

    await tapText(tester, 'Profil');
    await tapText(tester, 'Pengaturan');
    expect(find.text('Mode Uji Coba'), findsNothing);
    await tapText(tester, 'Keluar');
    await tapText(tester, 'Ya, keluar');

    // Login dengan akun mahasiswa lain (Budi) pada perangkat yang sudah terikat ke Siti.
    await loginWithCredentials(tester, '220101001', 'mahasiswa123');
    expect(find.text('Perangkat tidak cocok'), findsOneWidget);
  });
}
