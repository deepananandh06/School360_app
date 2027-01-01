import 'academic_api.dart';
import 'announcement_api.dart';
import 'api_client.dart';
import 'attendance_api.dart';
import 'auth_api.dart';
import 'certificate_api.dart';
import 'exam_api.dart';
import 'fee_api.dart';
import 'homework_api.dart';
import 'leave_api.dart';
import 'marks_api.dart';
import 'message_api.dart';
import 'notification_api.dart';
import 'parent_api.dart';
import 'payment_api.dart';
import 'payroll_api.dart';
import 'staff_api.dart';
import 'staff_attendance_api.dart';
import 'student_api.dart';

/// Single bundle of the Dio client plus every per-resource API wrapper,
/// so the rest of the app only needs one object from Provider.
class AppApis {
  AppApis({required OnSessionExpired onSessionExpired})
      : client = ApiClient(onSessionExpired: onSessionExpired) {
    auth = AuthApi(client);
    staff = StaffApi(client);
    academic = AcademicApi(client);
    attendance = AttendanceApi(client);
    staffAttendance = StaffAttendanceApi(client);
    student = StudentApi(client);
    fee = FeeApi(client);
    marks = MarksApi(client);
    message = MessageApi(client);
    payroll = PayrollApi(client);
    leave = LeaveApi(client);
    homework = HomeworkApi(client);
    announcement = AnnouncementApi(client);
    notification = NotificationApi(client);
    exam = ExamApi(client);
    payment = PaymentApi(client);
    certificate = CertificateApi(client);
    parent = ParentApi(client);
  }

  final ApiClient client;
  late final AuthApi auth;
  late final StaffApi staff;
  late final AcademicApi academic;
  late final AttendanceApi attendance;
  late final StaffAttendanceApi staffAttendance;
  late final StudentApi student;
  late final FeeApi fee;
  late final MarksApi marks;
  late final MessageApi message;
  late final PayrollApi payroll;
  late final LeaveApi leave;
  late final HomeworkApi homework;
  late final AnnouncementApi announcement;
  late final NotificationApi notification;
  late final ExamApi exam;
  late final PaymentApi payment;
  late final CertificateApi certificate;
  late final ParentApi parent;
}
