import 'package:flutter_test/flutter_test.dart';
import 'package:yuk_hadir_frontend/main.dart';

void main() {
  testWidgets('YukHadirApp bisa di-render', (WidgetTester tester) async {
    await tester.pumpWidget(const YukHadirApp());
    await tester.pump();
    expect(find.byType(YukHadirApp), findsOneWidget);
  });
}
