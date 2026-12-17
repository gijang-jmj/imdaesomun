import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imdaesomun/src/core/services/dio_service.dart';

void main() {
  late Dio dio;
  late List<String?> sent;
  late String? stored;
  late int fetches;
  late Future<String> Function() fetch;
  late int Function(String? key) status;
  late String message;
  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    sent = [];
    stored = null;
    fetches = 0;
    message = 'Unauthorized';
    fetch = () async => 'new';
    status = (_) => 200;
    dio.interceptors.add(
      ApiKeyInterceptor(
        dio,
        read: () async => stored,
        write: (key) async {
          stored = key;
        },
        fetch: () {
          fetches++;
          return fetch();
        },
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          final key = request.headers['x-imdaesomun-api-key'] as String?;
          sent.add(key);
          final code = status(key);
          final response = Response<dynamic>(
            requestOptions: request,
            statusCode: code,
            data: {'error': message},
          );
          if (code == 200) {
            handler.resolve(response);
          } else {
            handler.reject(
              DioException.badResponse(
                statusCode: code,
                requestOptions: request,
                response: response,
              ),
              true,
            );
          }
        },
      ),
    );
  });
  tearDown(() => dio.close());

  test('first parallel requests fetch once and reuse the stored key', () async {
    final ready = Completer<String>();
    fetch = () => ready.future;
    final requests = Future.wait(List.generate(4, (_) => dio.get('/notices')));
    await pumpEventQueue();
    expect(sent, isEmpty);
    expect(fetches, 1);
    ready.complete('new');
    await requests;
    await dio.get('/next');
    expect(sent, List.filled(5, 'new'));
    expect(stored, 'new');
    expect(fetches, 1);
  });
  test('cached key needs no network refresh', () async {
    stored = 'valid';
    await dio.get('/notices');
    expect(sent, ['valid']);
    expect(fetches, 0);
  });
  for (final code in [401, 403]) {
    test('rotates a rejected key on auth $code and retries once', () async {
      stored = 'old';
      if (code == 403) message = 'Missing App Check token or invalid API Key';
      status = (key) => key == 'new' ? 200 : code;
      await dio.get('/notices');
      expect(sent, ['old', 'new']);
      expect(fetches, 1);
    });
  }
  test('parallel 401 responses share one refresh', () async {
    stored = 'old';
    status = (key) => key == 'new' ? 200 : 401;
    await Future.wait(List.generate(4, (_) => dio.get('/notices')));
    expect(sent.where((key) => key == 'new'), hasLength(4));
    expect(fetches, 1);
  });
  test('repeated 401 stops after one retry', () async {
    stored = 'old';
    status = (_) => 401;
    await expectLater(dio.get('/notices'), throwsA(isA<DioException>()));
    expect(sent, ['old', 'new']);
    expect(fetches, 1);
  });
  test('a different 403 is never retried', () async {
    stored = 'old';
    message = 'Invalid App Check token';
    status = (_) => 403;
    await expectLater(dio.get('/notices'), throwsA(isA<DioException>()));
    expect(sent, ['old']);
    expect(fetches, 0);
  });
  test(
    'empty or failed config sends nothing and a later request can recover',
    () async {
      fetch = () async => '  ';
      await expectLater(dio.get('/notices'), throwsA(isA<DioException>()));
      fetch = () async => throw StateError('offline');
      await expectLater(dio.get('/notices'), throwsA(isA<DioException>()));
      expect(stored, isNull);
      expect(sent, isEmpty);
      fetch = () async => 'new';
      await dio.get('/notices');
      expect(sent, ['new']);
    },
  );
}
