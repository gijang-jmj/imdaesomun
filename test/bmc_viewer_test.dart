import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imdaesomun/src/core/services/bmc_viewer.dart';

void main() {
  final converter = Uri.https('www.bmc.busan.kr', '/sn3hcvConvert.jsp', {
    'streFileNm': '179559927111173.pdf',
    'fileStreCours': '/BBS_0000004/',
    'orignlFileNm': '청년 공고 1부.pdf',
    'type': 'bbs',
  });
  const viewer =
      '/skin/doc.html?fn=179559927111173.pdf&rs=/upload/synap/result/202612/';
  late Dio client;
  late List<RequestOptions> requests;
  String? location;
  setUp(() {
    requests = [];
    client = Dio();
    client.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          final headers = Headers();
          if (location != null) headers.set('Location', location!);
          handler.resolve(
            Response<String>(
              requestOptions: options,
              headers: headers,
              statusCode: 302,
            ),
          );
        },
      ),
    );
  });
  tearDown(() => client.close());

  test(
    'BMC converter runs once over HTTPS; the HTTP target is never requested',
    () async {
      location = 'http://bmc.busan.kr$viewer';
      final result = await resolveDocumentUri(converter, client: client);
      expect(requests.single.uri, converter);
      expect(requests.single.followRedirects, isFalse);
      expect(requests.single.headers, isNot(contains('x-imdaesomun-api-key')));
      expect(result.toString(), 'https://bmc.busan.kr$viewer');
    },
  );

  test('resolves relative and already secure viewer locations', () async {
    for (final target in [viewer, 'https://www.bmc.busan.kr$viewer']) {
      location = target;
      expect(
        (await resolveDocumentUri(converter, client: client)).toString(),
        'https://www.bmc.busan.kr$viewer',
      );
    }
  });

  test('rejects missing or unexpected converter destinations', () async {
    for (final target in [
      null,
      '',
      'https://bmc.busan.kr.example.invalid$viewer',
      'http://example.invalid$viewer',
      'https://user@bmc.busan.kr$viewer',
      'https://bmc.busan.kr:8443$viewer',
      '/skin/doc.html',
      '/login',
      'javascript:alert(1)',
    ]) {
      location = target;
      await expectLater(
        resolveDocumentUri(converter, client: client),
        throwsFormatException,
      );
    }
  });

  test('cached BMC viewer links are upgraded without re-conversion', () async {
    expect(
      (await resolveDocumentUri(
        Uri.parse('http://bmc.busan.kr$viewer'),
        client: client,
      )).scheme,
      'https',
    );
    expect(requests, isEmpty);
  });

  test('other agency links are unchanged', () async {
    for (final link in [
      'https://gh.or.kr/gh/conv.do',
      'https://www.i-sh.co.kr/view',
      'https://www.ih.co.kr/preview',
    ]) {
      final uri = Uri.parse(link);
      expect(await resolveDocumentUri(uri, client: client), uri);
    }
    expect(requests, isEmpty);
  });
}
