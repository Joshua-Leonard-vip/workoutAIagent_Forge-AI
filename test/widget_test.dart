import 'package:flutter_test/flutter_test.dart';
import 'package:forge_ai/app.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ForgeApp());
    await tester.pump();
  });
}
