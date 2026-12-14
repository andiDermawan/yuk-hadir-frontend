import 'package:flutter_test/flutter_test.dart';
import 'package:yuk_hadir/main.dart';

void main() {
  testWidgets('splash lalu login', (tester) async {
    await tester.pumpWidget(const YukHadirApp());
    expect(find.text('YUKHADIR!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
  });
}
