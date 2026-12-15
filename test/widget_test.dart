import 'package:flutter_test/flutter_test.dart';
import 'package:bahari_mart/main.dart';

void main() {
  testWidgets('BAHARI MART app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const BahariMartApp());
    await tester.pump();

    expect(find.textContaining('BAHARI MART', skipOffstage: false), findsWidgets);
  });
}