import 'package:dio/dio.dart';

const _hosts = {'www.bmc.busan.kr', 'bmc.busan.kr'};

bool isBmcUri(Uri uri) =>
    _hosts.contains(uri.host) &&
    (uri.scheme == 'https' || uri.scheme == 'http') &&
    !uri.hasPort &&
    uri.userInfo.isEmpty;

// BMC returns a dated viewer URL. Resolve it on each open, without following
// the converter's HTTP redirect or forwarding the app's API credentials.
Future<Uri> resolveDocumentUri(Uri source, {Dio? client}) async {
  if (!isBmcUri(source)) return source;
  final secure = source.replace(scheme: 'https');
  if (secure.path != '/sn3hcvConvert.jsp') return secure;

  const timeout = Duration(seconds: 15);
  final dio =
      client ??
      Dio(BaseOptions(connectTimeout: timeout, receiveTimeout: timeout));
  try {
    final response = await dio.getUri<String>(
      secure,
      options: Options(
        followRedirects: false,
        responseType: ResponseType.plain,
        validateStatus:
            (status) => const {301, 302, 303, 307, 308}.contains(status),
      ),
    );
    final location = response.headers.value('location');
    if (location == null || location.isEmpty) {
      throw const FormatException('Missing BMC viewer location');
    }
    final viewer = secure.resolve(location);
    if (!isBmcUri(viewer) ||
        viewer.path != '/skin/doc.html' ||
        (viewer.queryParameters['fn'] ?? '').isEmpty ||
        (viewer.queryParameters['rs'] ?? '').isEmpty) {
      throw const FormatException('Invalid BMC viewer location');
    }
    return viewer.replace(scheme: 'https');
  } finally {
    if (client == null) dio.close();
  }
}
