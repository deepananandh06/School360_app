import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school360_app/features/auth/change_password_dialog.dart';
import 'package:school360_app/features/shared/notifications_screen.dart';
import 'package:school360_app/features/teacher/homework_screen.dart';

import 'support/fake_backend.dart';

void main() {
  testWidgets('homework is edited in place, and delete asks first', (tester) async {
    final backend = FakeBackend((c) => c.method == 'GET'
        ? page([
            {
              'id': 12,
              'academicYearId': 1,
              'classId': 2,
              'sectionId': 3,
              'subjectId': 4,
              'title': 'Fractions',
              'dueDate': '2026-01-05',
              'postedAt': '2026-01-01T10:00:00',
            }
          ])
        : null);
    await pumpScreen(tester, const HomeworkScreen(), backend);

    await tester.tap(find.byTooltip('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Edit homework'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Decimals');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(backend.of('PUT', '/api/v1/homework/12').single.body, {
      'academicYearId': 1,
      'classId': 2,
      'sectionId': 3,
      'subjectId': 4,
      'title': 'Decimals',
      'dueDate': '2026-01-05',
    });

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back'));
    await tester.pumpAndSettle();
    expect(backend.of('DELETE', '/api/v1/homework/12'), isEmpty);

    await tester.tap(find.byTooltip('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(backend.of('DELETE', '/api/v1/homework/12'), hasLength(1));
  });

  testWidgets('load more appends the next page and refresh starts over', (tester) async {
    Map<String, Object> note(int id) =>
        {'id': id, 'title': 'Note $id', 'message': 'm', 'isRead': true, 'createdAt': '2026-12-01T10:00:00'};
    final backend = FakeBackend((c) => page([note((c.query['page'] as int) + 1)], totalPages: 2));
    await pumpScreen(tester, const NotificationsScreen(), backend);

    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();
    expect(find.text('Note 1'), findsOneWidget);
    expect(find.text('Note 2'), findsOneWidget);
    expect(find.text('Load more'), findsNothing);

    await tester.fling(find.text('Note 1'), const Offset(0, 600), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Note 2'), findsNothing);
    expect(find.text('Load more'), findsOneWidget);
  });

  testWidgets('change password validates before sending', (tester) async {
    final sent = <List<String>>[];
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: ChangePasswordDialog(onSubmit: (a, b) async => sent.add([a, b]))),
    ));
    Future<void> fill(String current, String next, String confirm) async {
      await tester.enterText(find.widgetWithText(TextFormField, 'Current password'), current);
      await tester.enterText(find.widgetWithText(TextFormField, 'New password'), next);
      await tester.enterText(find.widgetWithText(TextFormField, 'Confirm new password'), confirm);
      await tester.tap(find.text('Update'));
      await tester.pump();
    }

    await fill('old', 'short', 'other');
    expect(find.text('Minimum 12 characters'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(sent, isEmpty);

    await fill('old', 'long-enough-password', 'long-enough-password');
    expect(sent, [
      ['old', 'long-enough-password']
    ]);
  });
}
