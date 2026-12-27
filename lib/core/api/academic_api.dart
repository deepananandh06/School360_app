import '../models/academic_models.dart';
import 'api_client.dart';

class AcademicApi {
  AcademicApi(this._client);
  final ApiClient _client;

  Future<List<TeacherSubjectAssignment>> myAssignments(int teacherId) async {
    final response = await _client.raw.get('/api/v1/teacher-subject-assignments/teacher/$teacherId');
    return (response.data as List<dynamic>)
        .map((e) => TeacherSubjectAssignment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<TimetableEntry>> myTimetable({required int academicYearId, required int teacherId}) async {
    final response = await _client.raw.get(
      '/api/v1/timetables/teacher',
      queryParameters: {'academicYearId': academicYearId, 'teacherId': teacherId},
    );
    return (response.data as List<dynamic>)
        .map((e) => TimetableEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<StudentClassAssignment>> classRoster({
    required int academicYearId,
    required int classId,
    required int sectionId,
    int page = 0,
    int size = 200,
  }) async {
    final response = await _client.raw.get(
      '/api/v1/student-class-assignments',
      queryParameters: {
        'academicYearId': academicYearId,
        'classId': classId,
        'sectionId': sectionId,
        'page': page,
        'size': size,
      },
    );
    final content = (response.data as Map<String, dynamic>)['content'] as List<dynamic>? ?? [];
    return content.map((e) => StudentClassAssignment.fromJson(e as Map<String, dynamic>)).toList();
  }
}
