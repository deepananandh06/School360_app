import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school360_app/features/auth/forgot_password_dialog.dart';

void main() {
  testWidgets('validates the email, sends it and confirms', (tester) async {
    final sent = <String>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ForgotPasswordDialog(onSubmit: (email) async => sent.add(email))),
    ));

    await tester.tap(find.text('Send link'));
    await tester.pump();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(sent, isEmpty);

    await tester.enterText(find.byType(TextFormField), ' parent@example.com ');
    await tester.tap(find.text('Send link'));
    await tester.pumpAndSettle();
    expect(sent, ['parent@example.com']);
    expect(find.text('Check your email'), findsOneWidget);
  });
}
