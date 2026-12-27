import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/marks_models.dart';
import 'api_client.dart';

class MarksApi {
  MarksApi(this._client);
  final ApiClient _client;

  /// TEACHING and PRINCIPAL can list exams via ExamApi, but PARENT still
  /// has no EXAM screen permission -- the report card screen's manual
  /// "Enter examId" field stays for the parent side for that reason.
  Future<ReportCard> reportCard({required int examId, required int studentId}) async {
    final response = await _client.raw.get('/api/v1/student-marks/report-card/$examId/$studentId');
    return ReportCard.fromJson(response.data as Map<String, dynamic>);
  }

  /// TEACHING/PRINCIPAL and PARENT both have STUDENT_MARK:VIEW, so both
  /// sides can download the consolidated PDF, not just the raw JSON above.
  Future<Uint8List> downloadReportCardPdf({required int studentId, required int examId}) async {
    final response = await _client.raw.get(
      '/api/v1/report-cards/student/$studentId/exam/$examId',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data as List<int>);
  }

  Future<List<StudentMark>> marksForExamSubject(int examSubjectId) async {
    final response = await _client.raw.get('/api/v1/student-marks/exam-subject/$examSubjectId');
    return (response.data as List<dynamic>)
        .map((e) => StudentMark.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> enterMark({
    required int examSubjectId,
    required int studentId,
    required double marksObtained,
    String? remarks,
  }) {
    return _client.raw.post(
      '/api/v1/student-marks',
      data: {
        'examSubjectId': examSubjectId,
        'studentId': studentId,
        'marksObtained': marksObtained,
        if (remarks != null) 'remarks': remarks,
      },
    );
  }

  Future<void> bulkEnterMarks({
    required int examSubjectId,
    required List<StudentMarkEntry> entries,
  }) {
    return _client.raw.post(
      '/api/v1/student-marks/bulk',
      data: {
        'examSubjectId': examSubjectId,
        'entries': entries
            .map((e) => {
                  'studentId': e.studentId,
                  'marksObtained': e.marksObtained,
                  if (e.remarks != null && e.remarks!.isNotEmpty) 'remarks': e.remarks,
                })
            .toList(),
      },
    );
  }
}
