import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuk_hadir/main.dart';
import 'package:yuk_hadir/theme.dart';

void main() {
  testWidgets('splash, onboarding, lalu login', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const YukHadirApp());
    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
  });

  // Setiap halaman harus tampil tanpa error di layar kecil.
  for (final entry in screens.entries) {
    testWidgets('halaman ${entry.key} tampil', (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
          MaterialApp(theme: buildTheme(), home: Builder(builder: entry.value)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
