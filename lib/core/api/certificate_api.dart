import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'api_client.dart';

class CertificateApi {
  CertificateApi(this._client);
  final ApiClient _client;

  /// Only PRINCIPAL and PARENT have the CERTIFICATE permission -- a parent
  /// can request a bonafide certificate for their own child.
  Future<Uint8List> bonafide(int studentId) async {
    final response = await _client.raw.post(
      '/api/v1/certificates/student/$studentId/bonafide',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data as List<int>);
  }
}
