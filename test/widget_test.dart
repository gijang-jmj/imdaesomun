import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:imdaesomun/src/core/providers/dio_provider.dart';
import 'package:imdaesomun/src/core/services/dio_service.dart';
import 'package:imdaesomun/src/ui/pages/home/widgets/notice_card.dart';
import 'package:imdaesomun/src/ui/pages/home/widgets/sh_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'first launch authenticates both requests and displays SH notices',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
      addTearDown(() => dio.close());
      String? stored;
      final paths = <String>[];
      dio.interceptors.add(
        ApiKeyInterceptor(
          dio,
          read: () async => stored,
          write: (key) async {
            stored = key;
          },
          fetch: () async => 'test-key',
        ),
      );
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            if (request.headers['x-imdaesomun-api-key'] != 'test-key') {
              handler.reject(DioException(requestOptions: request));
              return;
            }
            paths.add(request.path);
            handler.resolve(
              Response<dynamic>(
                requestOptions: request,
                statusCode: 200,
                data:
                    request.path == '/getLatestScrapeTs'
                        ? <String, dynamic>{'sh': '1'}
                        : [
                          <String, dynamic>{
                            'id': 'sh-1',
                            'seq': '1',
                            'no': 1,
                            'title': '서울 임대주택 모집',
                            'department': '주택공급부',
                            'regDate': 1752246000000,
                            'hits': 10,
                            'corporation': 'sh',
                            'files': [],
                            'contents': [],
                            'link': 'https://example.invalid/1',
                          },
                        ],
              ),
            );
          },
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [dioProvider.overrideWithValue(dio)],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(child: ShSection(index: 0)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(paths, ['/getLatestScrapeTs', '/getShNotices']);
      expect(
        tester.widget<NoticeCard>(find.byType(NoticeCard)).title,
        '서울 임대주택 모집',
      );
      expect(find.text('공고 불러오기에 실패했어요'), findsNothing);
    },
  );
}
