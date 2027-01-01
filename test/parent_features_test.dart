import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:school360_app/core/models/student_models.dart';
import 'package:school360_app/features/parent/child_detail_screen.dart';

import 'support/fake_backend.dart';

void main() {
  final child = StudentSummary(id: 7, admissionNumber: 'ADM7', firstName: 'Asha', status: 'ACTIVE', gender: 'FEMALE');

  final messages = <Map<String, Object>>[];
  final passes = <Map<String, Object>>[];

  Object? handle(Call c) {
    switch ('${c.method} ${c.path}') {
      case 'GET /api/v1/student-fees/student/7/pending':
        return <Object>[];
      case 'GET /api/v1/classes':
        return page([
          {'id': 2, 'name': 'Grade 5', 'academicYearId': 1, 'academicYearName': '2026-27'},
          {'id': 9, 'name': 'Old Grade', 'academicYearId': 99, 'academicYearName': '2019-20'},
        ]);
      case 'GET /api/v1/sections/2':
        return page([{'id': 3, 'name': 'A'}]);
      case 'GET /api/v1/student-class-assignments':
        return page([{'id': 44, 'studentId': 7, 'studentName': 'Asha'}]);
      case 'GET /api/attendance/student/summary':
        return {'totalSessions': 10, 'presentSessions': 9, 'attendancePercentage': 90.0};
      case 'GET /api/attendance/student':
        return [{'attendanceDate': '2026-12-18', 'session': 'MORNING', 'status': 'HALF_DAY'}];
      case 'GET /api/v1/homework/student':
        return page([
          {
            'id': 1,
            'title': 'Fractions',
            'subjectName': 'Maths',
            'teacherName': 'R Kumar',
            'dueDate': '2027-01-05',
            'postedAt': '2026-12-30T10:00:00',
          }
        ]);
      case 'GET /api/v1/exams':
        return page([
          {'id': 5, 'name': 'Half yearly', 'examType': 'HALF_YEARLY', 'startDate': '2026-12-01', 'endDate': '2026-12-10'}
        ]);
      case 'GET /api/v1/student-marks/report-card/5/7':
        return {'examName': 'Half yearly', 'totalMarksObtained': 80, 'totalMaxMarks': 100, 'percentage': 80, 'subjects': []};
      case 'GET /api/v1/parent-messages/student/7':
        return page(messages);
      case 'POST /api/v1/parent-messages':
        final m = {'id': 1, 'studentId': 7, 'senderName': 'Parent', 'body': (c.body as Map)['body'] as String};
        messages.add(m);
        return m;
      case 'GET /api/v1/book-issues/student/7':
        return page([
          {'id': 1, 'bookTitle': 'Matilda', 'issuedDate': '2026-12-01', 'dueDate': '2026-12-15', 'status': 'ISSUED', 'overdue': true}
        ]);
      case 'GET /api/v1/transport/assignments/student/7':
        return 404;
      case 'GET /api/v1/gate-passes/student/7':
        return page(passes);
      case 'POST /api/v1/gate-passes':
        passes.add({'id': 3, 'reason': (c.body as Map)['reason'] as String, 'pickupTime': '2027-01-02T12:00:00', 'status': 'PENDING'});
        return passes.last;
      case 'PUT /api/v1/gate-passes/3/cancel':
        passes.single['status'] = 'CANCELLED';
        return passes.single;
    }
    fail('Unexpected request: ${c.method} ${c.path}');
  }

  setUp(() {
    messages.clear();
    passes.clear();
  });

  Future<void> openTab(WidgetTester tester, String name) async {
    await tester.ensureVisible(find.widgetWithText(Tab, name));
    await tester.tap(find.widgetWithText(Tab, name));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String label, String option) async {
    await tester.tap(find.widgetWithText(DropdownButtonFormField<int>, label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option).last);
    await tester.pumpAndSettle();
  }

  testWidgets('picking a class shows attendance, and the choice carries to homework', (tester) async {
    final backend = FakeBackend(handle);
    await pumpScreen(tester, ChildDetailScreen(student: child), backend);

    await openTab(tester, 'Attendance');
    await choose(tester, 'Academic year', '2026-27');
    await tester.tap(find.widgetWithText(DropdownButtonFormField<int>, 'Class'));
    await tester.pumpAndSettle();
    expect(find.text('Old Grade'), findsNothing);
    await tester.tap(find.text('Grade 5').last);
    await tester.pumpAndSettle();
    await choose(tester, 'Section', 'A');

    expect(find.text('90.0% present'), findsOneWidget);
    expect(find.text('HALF DAY'), findsOneWidget);
    expect(backend.of('GET', '/api/attendance/student/summary').single.query['studentClassAssignmentId'], 44);

    await openTab(tester, 'Homework');
    expect(find.text('Fractions'), findsOneWidget);
  });

  testWidgets('report card is chosen from the exam list', (tester) async {
    await pumpScreen(tester, ChildDetailScreen(student: child), FakeBackend(handle));
    await openTab(tester, 'Report card');
    await choose(tester, 'Exam', 'Half yearly');
    expect(find.text('80 / 100 (80.0%)'), findsOneWidget);
  });

  testWidgets('parent sends a message', (tester) async {
    final backend = FakeBackend(handle);
    await pumpScreen(tester, ChildDetailScreen(student: child), backend);
    await openTab(tester, 'Messages');
    await tester.enterText(find.widgetWithText(TextField, 'Message to the school'), 'Running late');
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(backend.of('POST', '/api/v1/parent-messages').single.body, {'studentId': 7, 'body': 'Running late'});
    expect(find.text('Running late'), findsOneWidget);
  });

  testWidgets('library, missing transport and profile', (tester) async {
    await pumpScreen(tester, ChildDetailScreen(student: child), FakeBackend(handle));
    await openTab(tester, 'Library');
    expect(find.text('OVERDUE'), findsOneWidget);
    await openTab(tester, 'Transport');
    expect(find.text('No transport route assigned yet.'), findsOneWidget);
    await openTab(tester, 'Profile');
    expect(find.text('FEMALE'), findsOneWidget);
  });

  testWidgets('gate pass is requested and then cancelled', (tester) async {
    final backend = FakeBackend(handle);
    await pumpScreen(tester, ChildDetailScreen(student: child), backend);
    await openTab(tester, 'Gate pass');

    await tester.enterText(find.widgetWithText(TextFormField, 'Reason'), 'Dentist');
    await tester.tap(find.text('Choose pickup time'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Request gate pass'));
    await tester.pumpAndSettle();

    final sent = backend.of('POST', '/api/v1/gate-passes').single.body as Map;
    expect(sent['reason'], 'Dentist');
    expect(sent['pickupTime'], matches(r'^\d{4}-\d\d-\d\dT\d\d:\d\d:00$'));

    await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel pass'));
    await tester.pumpAndSettle();
    expect(find.textContaining('CANCELLED'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Cancel'), findsNothing);
  });
}
