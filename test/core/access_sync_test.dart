import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stb_core/network/access_sync.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/network/auth_interceptor.dart';
import 'package:stb_core/network/token_refresher.dart';
import 'package:stb_core/session/access_snapshot_storage.dart';
import 'package:stb_core/session/session_manager.dart';

import '../support/fake_api.dart';
import '../support/fixtures.dart';

class MemorySnapshotStorage implements AccessSnapshotStorage {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String json) async => value = json;

  @override
  Future<void> clear() async => value = null;
}

/// لقطة الوصول كما يعيدها `GET /auth/me`.
Map<String, dynamic> snapshotFor(
  String userId, {
  String version = 'v1',
  List<String> permissions = const ['view_leaves'],
}) => {
  'version': version,
  'user': {
    'id': userId,
    'tenantId': 't1',
    'employeeId': 'e1',
    'isSuperAdmin': false,
    'isSystemAdmin': false,
    'isDisclaimerAccepted': true,
    'role': {'id': 'r1', 'name': 'محاسب'},
  },
  'support': null,
  'locale': {'country': 'SA', 'currency': 'SAR', 'timezone': 'Asia/Riyadh'},
  'permissions': permissions,
  'branchIds': <String>[],
  'plan': {
    'unrestricted': false,
    'status': 'active',
    'features': <String>[],
    'quotas': <String, dynamic>{},
  },
};

void main() {
  late MemorySnapshotStorage storage;
  late SessionManager sessions;

  setUp(() {
    storage = MemorySnapshotStorage();
    sessions = SessionManager(MemoryTokenStorage(), snapshots: storage);
  });

  group('SessionManager and the access snapshot', () {
    test(
      'a thin token carries identity only, until the snapshot arrives',
      () async {
        var stale = 0;
        sessions.accessStale.listen((_) => stale++);

        await sessions.establish(tokensFor('u1'));
        await pumpEventQueue();
        expect(sessions.current!.permissions, isEmpty);
        expect(sessions.current!.accessVersion, isNull);
        expect(stale, 1);

        await sessions.applySnapshot(snapshotFor('u1'));
        expect(sessions.current!.permissions, {'view_leaves'});
        expect(sessions.current!.accessVersion, 'v1');
        expect(sessions.current!.currency, 'SAR');
        expect(storage.value, isNotNull);
      },
    );

    test('a refresh for the same user keeps the permissions it knew', () async {
      await sessions.establish(tokensFor('u1'));
      await sessions.applySnapshot(snapshotFor('u1'));

      await sessions.establish(tokensFor('u1', refresh: 'new'));
      expect(sessions.current!.permissions, {'view_leaves'});
    });

    test('another user on the device never inherits the snapshot', () async {
      await sessions.establish(tokensFor('u1'));
      await sessions.applySnapshot(snapshotFor('u1'));

      await sessions.establish(tokensFor('u2'));
      expect(sessions.current!.userId, 'u2');
      expect(sessions.current!.permissions, isEmpty);
      expect(storage.value, isNull);

      // لقطة وصلت متأخرة لمن خرج: لا تُطبَّق على الجديد
      await sessions.applySnapshot(snapshotFor('u1'));
      expect(sessions.current!.userId, 'u2');
      expect(sessions.current!.permissions, isEmpty);
    });

    test('the app opens with the saved snapshot, even offline', () async {
      storage.value = jsonEncode(snapshotFor('u1'));
      final reopened = SessionManager(
        MemoryTokenStorage(tokensFor('u1')),
        snapshots: storage,
      );

      final session = await reopened.restore();
      expect(session!.permissions, {'view_leaves'});
      expect(session.accessVersion, 'v1');
    });

    test(
      'a changed access version asks for a new snapshot; the same one does not',
      () async {
        await sessions.establish(tokensFor('u1'));
        await sessions.applySnapshot(snapshotFor('u1'));
        var stale = 0;
        sessions.accessStale.listen((_) => stale++);

        sessions
          ..noteAccessVersion('v1')
          ..noteAccessVersion(null);
        await pumpEventQueue();
        expect(stale, 0);

        sessions.noteAccessVersion('v2');
        await pumpEventQueue();
        expect(stale, 1);
      },
    );

    test('logging out clears the saved snapshot', () async {
      await sessions.establish(tokensFor('u1'));
      await sessions.applySnapshot(snapshotFor('u1'));

      await sessions.clear();
      expect(storage.value, isNull);
      expect(sessions.current, isNull);
    });
  });

  group('AccessSync', () {
    late String serverVersion;
    late bool online;
    late ApiClient api;
    late AccessSync sync;

    setUp(() {
      serverVersion = 'v1';
      online = true;
      final adapter = FakeAdapter((options) {
        if (!online) {
          throw DioException.connectionError(
            requestOptions: options,
            reason: 'offline',
          );
        }
        if (options.path == '/auth/me') {
          return jsonResponse(
            200,
            envelope(
              snapshotFor(
                'u1',
                version: serverVersion,
                permissions: serverVersion == 'v1'
                    ? ['view_leaves']
                    : ['view_leaves', 'approve_leave'],
              ),
            ),
          );
        }
        return ResponseBody.fromString(
          jsonEncode(envelope({'ok': true})),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            accessVersionHeader: [serverVersion],
          },
        );
      });
      final dio = Dio(BaseOptions(baseUrl: 'http://test'))
        ..httpClientAdapter = adapter;
      dio.interceptors.add(
        AuthInterceptor(sessions, TokenRefresher(sessions, Dio()), dio),
      );
      api = ApiClient(dio);
      sync = AccessSync(sessions, api)..start();
    });

    test(
      'loads the snapshot after login, and again when a reply says it changed',
      () async {
        await sessions.establish(tokensFor('u1'));
        await sync.load();
        expect(sessions.current!.accessVersion, 'v1');

        // المدير غيّر الدور: أول رد يحمل البصمة الجديدة
        serverVersion = 'v2';
        await api.getMap('/x');
        await pumpEventQueue();
        await sync.load();
        expect(sessions.current!.permissions, contains('approve_leave'));
        expect(sessions.current!.accessVersion, 'v2');
      },
    );

    test('offline it keeps what it knew', () async {
      await sessions.establish(tokensFor('u1'));
      await sync.load();

      online = false;
      expect(await sync.load(), isFalse);
      expect(sessions.current!.permissions, {'view_leaves'});
    });
  });
}
