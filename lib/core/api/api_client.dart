import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'api_config.dart';
import 'api_exception.dart';

typedef OnSessionExpired = void Function();

/// Wraps Dio with the same two behaviors the web app's `src/api/client.ts`
/// relies on: (1) the backend returns three different response shapes
/// (raw DTO, `ApiResponse<T>` envelope, `CommonResponse<T>` error envelope)
/// so every response is auto-unwrapped to just `T`; (2) a 401 triggers a
/// single deduped refresh-token call, then a one-time retry of the original
/// request, mirroring the web app's shared in-flight refresh promise.
class ApiClient {
  ApiClient({required this.onSessionExpired}) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        // The dev server sleeps when idle and has taken over four minutes to
        // answer its first request.
        connectTimeout: const Duration(seconds: 60),
        receiveTimeout: const Duration(seconds: 300),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
      ),
    );
    _dio.interceptors.add(
      InterceptorsWrapper(onRequest: _onRequest, onResponse: _onResponse, onError: _onError),
    );
  }

  late final Dio _dio;
  // Not final: the session owner (SessionProvider) is constructed after
  // this client, so it wires itself in once both exist. See main.dart.
  OnSessionExpired onSessionExpired;

  // Login/refresh never carry (or need) a bearer token, and must never
  // themselves trigger the refresh-and-retry flow below.
  static const _authFreePaths = {'/api/auth/login', '/api/auth/refresh'};

  Future<void>? _refreshing;

  Dio get raw => _dio;

  Future<void> _onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!_authFreePaths.contains(options.path)) {
      final token = await TokenStorage.instance.accessToken;
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  void _onResponse(Response response, ResponseInterceptorHandler handler) {
    response.data = _unwrap(response.data);
    handler.next(response);
  }

  dynamic _unwrap(dynamic data) {
    if (data is Map && data.containsKey('success') && data.containsKey('statusCode') && data.containsKey('data')) {
      return data['data'];
    }
    return data;
  }

  Future<void> _onError(DioException error, ErrorInterceptorHandler handler) async {
    final response = error.response;
    final isAuthFree = _authFreePaths.contains(error.requestOptions.path);
    final alreadyRetried = error.requestOptions.extra['retried'] == true;

    if (response?.statusCode == 401 && !isAuthFree && !alreadyRetried) {
      try {
        await _refreshAccessToken();
      } catch (_) {
        onSessionExpired();
        handler.reject(
          DioException(requestOptions: error.requestOptions, error: AuthExpiredException()),
        );
        return;
      }
      // The session is good from here on. A second 401 is about the request
      // itself (e.g. a wrong current password), so report it, don't sign out.
      try {
        final retryOptions = error.requestOptions;
        retryOptions.extra['retried'] = true;
        final token = await TokenStorage.instance.accessToken;
        retryOptions.headers['Authorization'] = 'Bearer $token';
        final retryResponse = await _dio.fetch(retryOptions);
        handler.resolve(retryResponse);
      } on DioException catch (retryError) {
        handler.reject(retryError);
      }
      return;
    }

    handler.reject(_toApiError(error));
  }

  Future<void> _refreshAccessToken() {
    return _refreshing ??= _doRefresh();
  }

  Future<void> _doRefresh() async {
    try {
      final refreshToken = await TokenStorage.instance.refreshToken;
      if (refreshToken == null) throw AuthExpiredException();
      final response = await _dio.post('/api/auth/refresh', data: {'refreshToken': refreshToken});
      final data = response.data as Map<String, dynamic>;
      await TokenStorage.instance.updateTokens(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
    } finally {
      _refreshing = null;
    }
  }

  DioException _toApiError(DioException error) {
    final data = error.response?.data;
    String message = 'Something went wrong. Please try again.';
    Map<String, String>? fieldErrors;
    if (data is Map) {
      final inner = data['data'];
      if (inner is Map) {
        fieldErrors = inner.map((k, v) => MapEntry(k.toString(), v.toString()));
        if (fieldErrors.isNotEmpty) message = fieldErrors.values.first;
      } else if (data['message'] is String) {
        message = data['message'] as String;
      }
    } else if (error.type == DioExceptionType.receiveTimeout) {
      message = 'The server is taking too long to respond. Please try again in a minute.';
    } else if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout) {
      message = 'Could not reach the server. Check your connection and try again.';
    }
    return DioException(
      requestOptions: error.requestOptions,
      response: error.response,
      type: error.type,
      error: ApiException(message, statusCode: error.response?.statusCode, fieldErrors: fieldErrors),
    );
  }
}
