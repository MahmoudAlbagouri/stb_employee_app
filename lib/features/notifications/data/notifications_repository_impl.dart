import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/network/event_stream_parser.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/app_notification.dart';
import '../domain/notification_catalog.dart';
import '../domain/notifications_repository.dart';
import 'notification_mapper.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  const NotificationsRepositoryImpl(this._api);

  static const _pageSize = 20;
  static const _maxBackoffSeconds = 60;

  final ApiClient _api;

  @override
  Future<NotificationsPage> inbox({
    int page = 1,
    String? group,
    bool unreadOnly = false,
  }) async {
    final json = await _api.getMap(
      '/notifications',
      query: {
        'page': page,
        'limit': _pageSize,
        'group': ?group,
        if (unreadOnly) 'unread': true,
      },
    );
    return NotificationsPage(
      items: json.mapList('data').map(notificationFromJson).toList(),
      page: json.integer('page', page),
      totalPages: json.integer('totalPages', 1),
      unread: json.integer('unread'),
    );
  }

  @override
  Future<AppNotification> detail(String id) async =>
      notificationFromJson(await _api.getMap('/notifications/$id'));

  @override
  Future<void> hide(String id) => _api.delete('/notifications/$id');

  @override
  Future<void> hideRead() => _api.post('/notifications/hide-read');

  @override
  Future<NotificationCatalog> catalog() async =>
      NotificationCatalog.fromJson(await _api.getMap('/notifications/types'));

  @override
  Future<Set<String>> mutedTypes() async =>
      _muted(await _api.getMap('/notifications/preferences'));

  @override
  Future<Set<String>> setMutedTypes(Set<String> types) async => _muted(
    (await _api.request(
              'PATCH',
              '/notifications/preferences',
              body: {'mutedTypes': types.toList()},
            )
            as Map<Object?, Object?>)
        .cast<String, dynamic>(),
  );

  Set<String> _muted(JsonMap json) => json.strList('mutedTypes').toSet();

  @override
  Future<void> markRead(String id) => _api.post('/notifications/$id/read');

  @override
  Future<void> markAllRead() => _api.post('/notifications/read-all');

  @override
  Future<void> acknowledge(String id) => _api.post('/notifications/$id/ack');

  /// متحكم لا مولّد `async*`: إلغاء المولّد وهو ينتظر حدثاً يعلّق حتى يصل الحدث
  /// التالي، فكان البث لا يُغلق في الخلفية ولا يُعاد عند العودة.
  @override
  Stream<NotificationEvent> events() {
    final cancel = CancelToken();
    late final StreamController<NotificationEvent> controller;
    controller = StreamController<NotificationEvent>(
      onListen: () => unawaited(_pump(controller, cancel)),
      onCancel: cancel.cancel,
    );
    return controller.stream;
  }

  Future<void> _pump(
    StreamController<NotificationEvent> controller,
    CancelToken cancel,
  ) async {
    var backoff = 2;
    while (!cancel.isCancelled) {
      try {
        final bytes = await _api.openStream(
          '/notifications/stream',
          cancelToken: cancel,
        );
        backoff = 2;
        await for (final event in parseEventStream(bytes)) {
          final parsed = _parse(event);
          if (parsed != null && !cancel.isCancelled) controller.add(parsed);
        }
      } on SessionExpiredFailure {
        break;
      } on AppFailure {
        // انقطاع أو سيرفر يُعاد تشغيله: يُعاد الاتصال بعد انتظار
      } on DioException {
        // انقطع البث أثناء قراءته، أو أُلغي
      }
      if (cancel.isCancelled) break;
      await Future.any([
        Future<void>.delayed(Duration(seconds: backoff)),
        cancel.whenCancel,
      ]);
      backoff = (backoff * 2).clamp(2, _maxBackoffSeconds);
    }
    await controller.close();
  }

  NotificationEvent? _parse(ServerEvent event) {
    final Object? data;
    try {
      data = jsonDecode(event.data);
    } on FormatException {
      return null;
    }
    if (data is! Map) return null;
    final json = data.cast<String, dynamic>();
    return switch (event.name) {
      'notification' => NotificationReceived(notificationFromJson(json)),
      'sync' => NotificationsSynced(unread: json.intOrNull('unread')),
      _ => null,
    };
  }
}
