import 'package:dio/dio.dart';

import '../models/auth_models.dart';
import 'api_client.dart';

class AuthApi {
  AuthApi(this._client);
  final ApiClient _client;

  Future<LoginResult> login(String username, String password) async {
    final response = await _client.raw.post(
      '/api/auth/login',
      data: {'username': username, 'password': password},
    );
    return LoginResult.fromJson(response.data as Map<String, dynamic>);
  }

  Future<CurrentUser> me() async {
    final response = await _client.raw.get('/api/auth/me');
    return CurrentUser.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> logout(String refreshToken) async {
    try {
      await _client.raw.post('/api/auth/logout', data: {'refreshToken': refreshToken});
    } on DioException {
      // Best-effort: local session is cleared regardless of server outcome.
    }
  }

  Future<void> changePassword(String currentPassword, String newPassword) {
    return _client.raw.post(
      '/api/auth/change-password',
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
    );
  }

  Future<void> forgotPassword(String email) {
    return _client.raw.post('/api/auth/forgot-password', data: {'email': email});
  }
}
