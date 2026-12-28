import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/network/api_error_parser.dart';
import 'package:stb_core/network/auth_interceptor.dart';
import 'package:stb_core/network/event_stream_parser.dart';
import 'package:stb_core/network/token_refresher.dart';
import 'package:stb_core/session/session_manager.dart';

import '../support/fake_api.dart';
import '../support/fixtures.dart';

void main() {
  group('failureFromDio', () {
    RequestOptions options() => RequestOptions(path: '/x');

    AppFailure fromStatus(int status, [Object? body]) => failureFromDio(
      DioException.badResponse(
        statusCode: status,
        requestOptions: options(),
        response: Response(
          requestOptions: options(),
          statusCode: status,
          data: body,
        ),
      ),
    );

    test('no response means the network, not the server', () {
      expect(
        failureFromDio(
          DioException.connectionError(
            requestOptions: options(),
            reason: 'down',
          ),
        ),
        isA<NetworkFailure>(),
      );
    });

    test('a proxy error page is never shown as a message', () {
      expect(fromStatus(502, '<html>'), isA<ServerBusyFailure>());
    });

    test('402 asks for the company admin, without any purchase prompt', () {
      final failure = fromStatus(402, {'message': 'جدد الآن'});
      expect(failure, isA<SubscriptionFailure>());
      expect(failure.message, contains('إدارة شركتك'));
    });

    test('validation errors show their first message', () {
      expect(
        fromStatus(400, {
          'message': ['المبلغ مطلوب', 'التاريخ مطلوب'],
        }).message,
        'المبلغ مطلوب',
      );
    });
  });

  group('token refresh', () {
    late SessionManager sessions;
    late FakeAdapter refreshAdapter;
    late FakeAdapter apiAdapter;
    late ApiClient api;
    var refreshStatus = 201;

    setUp(() async {
      refreshStatus = 201;
      sessions = SessionManager(MemoryTokenStorage());
      await sessions.establish(tokensFor('u1'));

      refreshAdapter = FakeAdapter((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return jsonResponse(
          refreshStatus,
          envelope({
            'accessToken': tokensFor('u1', refresh: 'new').accessToken,
            'refreshToken': 'new',
          }),
        );
      });
      final refresher = TokenRefresher(
        sessions,
        Dio()..httpClientAdapter = refreshAdapter,
      );

      final dio = Dio(BaseOptions(baseUrl: 'http://test'));
      dio.interceptors.add(AuthInterceptor(sessions, refresher, dio));
      apiAdapter = FakeAdapter((options) {
        final isRetry = options.extra['stb_retried'] == true;
        return jsonResponse(
          isRetry ? 200 : 401,
          isRetry ? envelope({'ok': true}) : {'message': 'expired'},
        );
      });
      dio.httpClientAdapter = apiAdapter;
      api = ApiClient(dio);
    });

    test('ten expired requests share a single refresh', () async {
      await Future.wait(List.generate(10, (_) => api.getMap('/x')));

      expect(refreshAdapter.requests, hasLength(1));
      expect(sessions.refreshToken, 'new');
    });

    test('a rejected refresh ends the session', () async {
      refreshStatus = 401;

      await expectLater(
        api.getMap('/x'),
        throwsA(isA<SessionExpiredFailure>()),
      );
      expect(sessions.current, isNull);
    });

    test('a server hiccup during refresh keeps the session', () async {
      refreshStatus = 503;

      await expectLater(api.getMap('/x'), throwsA(isA<NetworkFailure>()));
      expect(sessions.current, isNotNull);
    });
  });

  group('parseEventStream', () {
    Stream<List<int>> bytes(List<String> chunks) =>
        Stream.fromIterable(chunks.map(utf8.encode));

    test('skips pings and joins events split across chunks', () async {
      final events = await parseEventStream(
        bytes([
          ': ping\n\n',
          'event: notification\nda',
          'ta: {"id":"1"}\n\n',
          'event: sync\ndata: {"unread":2}\n\n',
        ]),
      ).toList();

      expect(events.map((e) => e.name), ['notification', 'sync']);
      expect(events.first.data, '{"id":"1"}');
    });

    test('handles CRLF and Arabic text', () async {
      final events = await parseEventStream(
        bytes(['event: notification\r\ndata: {"title":"إجازة"}\r\n\r\n']),
      ).toList();

      expect(events.single.data, contains('إجازة'));
    });
  });
}
