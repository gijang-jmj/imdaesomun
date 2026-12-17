import 'package:dio/dio.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiKeyInterceptor extends Interceptor {
  static const _key = 'imdaesomun_api_key';
  static const _header = 'x-imdaesomun-api-key';
  static const _retried = 'imdaesomun_auth_retried';
  static const _storage = FlutterSecureStorage();

  final Dio _dio;
  final Future<String?> Function() _read;
  final Future<void> Function(String) _write;
  final Future<String> Function() _fetch;
  Future<String>? _pending;

  ApiKeyInterceptor(
    this._dio, {
    Future<String?> Function()? read,
    Future<void> Function(String)? write,
    Future<String> Function()? fetch,
  }) : _read = read ?? (() => _storage.read(key: _key)),
       _write = write ?? ((value) => _storage.write(key: _key, value: value)),
       _fetch = fetch ?? _fetchRemoteKey;

  static Future<String> _fetchRemoteKey() async {
    final config = FirebaseRemoteConfig.instance;
    // Only fetch on a cache miss or a rejected key, including recent rotations.
    await config.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: Duration.zero,
      ),
    );
    await config.fetchAndActivate();
    return config.getString(_key);
  }

  Future<String> _load({String? rejected}) async {
    // A different request may already have replaced the rejected key.
    final stored = await _read();
    if (stored != null && stored.trim().isNotEmpty && stored != rejected) {
      return stored;
    }
    return _pending ??= _refresh().whenComplete(() => _pending = null);
  }

  Future<String> _refresh() async {
    final key = await _fetch();
    if (key.trim().isEmpty) throw StateError('Missing mobile API key');
    await _write(key);
    return key;
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra[_retried] != true) {
      try {
        options.headers[_header] = await _load();
      } catch (e, stack) {
        handler.reject(
          DioException(requestOptions: options, error: e, stackTrace: stack),
        );
        return;
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    final response = err.response;
    final body = response?.data;
    // Older functions used 403 for missing credentials. Other 403s are final.
    final missingCredentials =
        response?.statusCode == 403 &&
        body is Map &&
        body['error'] == 'Missing App Check token or invalid API Key';
    if (request.extra[_retried] == true ||
        (response?.statusCode != 401 && !missingCredentials)) {
      handler.next(err);
      return;
    }

    try {
      final rejected = request.headers[_header] as String?;
      final key = await _load(rejected: rejected);
      if (key == rejected) {
        handler.next(err);
        return;
      }
      request.extra[_retried] = true;
      request.headers[_header] = key;
      handler.resolve(await _dio.fetch<dynamic>(request));
    } on DioException catch (retryError) {
      handler.next(retryError);
    } catch (_) {
      handler.next(err);
    }
  }
}
