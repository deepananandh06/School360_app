import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:school360_app/core/api/app_apis.dart';
import 'package:school360_app/features/auth/session_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Call {
  Call(this.method, this.path, this.query, this.body);
  final String method;
  final String path;
  final Map<String, dynamic> query;
  final dynamic body;
}

/// Answers Dio requests from a handler and records every call. A handler
/// returning an int answers with that HTTP status.
class FakeBackend implements HttpClientAdapter {
  FakeBackend(this.handler);

  final Object? Function(Call call) handler;
  final calls = <Call>[];

  List<Call> of(String method, String path) => calls.where((c) => c.method == method && c.path == path).toList();

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final call = Call(options.method, options.path, options.queryParameters, options.data);
    calls.add(call);
    final result = handler(call);
    final status = result is int ? result : 200;
    return ResponseBody.fromString(
      jsonEncode({'success': status == 200, 'statusCode': status, 'data': result is int ? null : result}),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> page(List<Object> content, {int totalPages = 1}) =>
    {'content': content, 'totalPages': totalPages, 'totalElements': content.length};

/// Pumps [screen] with providers wired to [backend].
Future<AppApis> pumpScreen(WidgetTester tester, Widget screen, FakeBackend backend) async {
  FlutterSecureStorage.setMockInitialValues({});
  SharedPreferences.setMockInitialValues({});
  tester.binding.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('razorpay_flutter'), (_) async => null);
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final apis = AppApis(onSessionExpired: () {});
  apis.client.raw.httpClientAdapter = backend;
  await tester.pumpWidget(MultiProvider(
    providers: [
      Provider<AppApis>.value(value: apis),
      ChangeNotifierProvider(create: (_) => SessionProvider(apis)),
    ],
    child: MaterialApp(home: screen),
  ));
  await tester.pumpAndSettle();
  return apis;
}
