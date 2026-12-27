import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, String>? fieldErrors;

  ApiException(this.message, {this.statusCode, this.fieldErrors});

  @override
  String toString() => message;
}

class AuthExpiredException extends ApiException {
  AuthExpiredException() : super('Your session has expired. Please log in again.');
}

/// Dio wraps our ApiException inside DioException.error; this unwraps
/// either shape to a message safe to show in the UI.
String describeApiError(Object error) {
  if (error is ApiException) return error.message;
  if (error is DioException && error.error is ApiException) {
    return (error.error as ApiException).message;
  }
  return 'Something went wrong. Please try again.';
}
