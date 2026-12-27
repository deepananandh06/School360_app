import '../models/exam_models.dart';
import '../models/staff_models.dart';
import 'api_client.dart';

/// Only TEACHING and PRINCIPAL have EXAM screen permission -- PARENT does
/// not, so the parent-side report card still has no way to list exams and
/// falls back to the exam ID the school shares directly.
class ExamApi {
  ExamApi(this._client);
  final ApiClient _client;

  Future<PageResult<Exam>> getAll({int page = 0, int size = 20}) async {
    final response = await _client.raw.get(
      '/api/v1/exams',
      queryParameters: {'page': page, 'size': size},
    );
    return PageResult.fromJson(response.data as Map<String, dynamic>, (json) => Exam.fromJson(json));
  }

  Future<List<ExamSubject>> subjectsForExam(int examId) async {
    final response = await _client.raw.get('/api/v1/exam-subjects/exam/$examId');
    return (response.data as List<dynamic>)
        .map((e) => ExamSubject.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
