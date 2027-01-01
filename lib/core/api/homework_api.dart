import '../models/homework_models.dart';
import '../models/staff_models.dart';
import 'api_client.dart';

class HomeworkApi {
  HomeworkApi(this._client);
  final ApiClient _client;

  Future<Homework> create({
    required int academicYearId,
    required int classId,
    required int sectionId,
    required int subjectId,
    required String title,
    String? description,
    required DateTime dueDate,
  }) async {
    final response = await _client.raw.post(
      '/api/v1/homework',
      data: {
        'academicYearId': academicYearId,
        'classId': classId,
        'sectionId': sectionId,
        'subjectId': subjectId,
        'title': title,
        if (description != null && description.isNotEmpty) 'description': description,
        'dueDate': _dateOnly(dueDate),
      },
    );
    return Homework.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> update(
    int id, {
    required int academicYearId,
    required int classId,
    required int sectionId,
    required int subjectId,
    required String title,
    String? description,
    required DateTime dueDate,
  }) {
    return _client.raw.put(
      '/api/v1/homework/$id',
      data: {
        'academicYearId': academicYearId,
        'classId': classId,
        'sectionId': sectionId,
        'subjectId': subjectId,
        'title': title,
        if (description != null && description.isNotEmpty) 'description': description,
        'dueDate': _dateOnly(dueDate),
      },
    );
  }

  Future<void> delete(int id) {
    return _client.raw.delete('/api/v1/homework/$id');
  }

  Future<PageResult<Homework>> myPosted({int page = 0, int size = 20}) async {
    final response = await _client.raw.get(
      '/api/v1/homework/my',
      queryParameters: {'page': page, 'size': size},
    );
    return PageResult.fromJson(response.data as Map<String, dynamic>, (json) => Homework.fromJson(json));
  }

  Future<PageResult<Homework>> forStudent(int studentClassAssignmentId, {int page = 0, int size = 20}) async {
    final response = await _client.raw.get(
      '/api/v1/homework/student',
      queryParameters: {'studentClassAssignmentId': studentClassAssignmentId, 'page': page, 'size': size},
    );
    return PageResult.fromJson(response.data as Map<String, dynamic>, (json) => Homework.fromJson(json));
  }

  String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
