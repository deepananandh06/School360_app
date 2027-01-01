import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:school360_app/core/api/api_exception.dart';
import 'package:school360_app/core/api/app_apis.dart';

import 'support/fake_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(int, Object?)> changePassword({required int refreshStatus}) async {
    FlutterSecureStorage.setMockInitialValues({'access_token': 'a', 'refresh_token': 'r'});
    var expired = 0;
    final apis = AppApis(onSessionExpired: () => expired++);
    apis.client.raw.httpClientAdapter = FakeBackend((c) {
      if (c.path != '/api/auth/refresh') return 401;
      return refreshStatus == 200 ? {'accessToken': 'a2', 'refreshToken': 'r2'} : refreshStatus;
    });
    Object? error;
    try {
      await apis.auth.changePassword('wrong', 'another-long-password');
    } catch (e) {
      error = e;
    }
    return (expired, error);
  }

  test('a 401 that survives a good refresh does not sign the user out', () async {
    final (expired, error) = await changePassword(refreshStatus: 200);
    expect(expired, 0);
    expect(describeApiError(error!), isNot(contains('session has expired')));
  });

  test('a failed refresh signs the user out', () async {
    final (expired, _) = await changePassword(refreshStatus: 401);
    expect(expired, 1);
  });
}
