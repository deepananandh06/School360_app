import 'package:flutter_test/flutter_test.dart';

import 'package:school360_app/main.dart';

void main() {
  testWidgets('App boots to the login screen when no session is stored', (WidgetTester tester) async {
    await tester.pumpWidget(const School360App());
    // Avoid pumpAndSettle: the splash screen's indeterminate spinner
    // animates forever, so it never reports "settled".
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }

    expect(find.text('School360'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
