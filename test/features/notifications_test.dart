import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stp_employee/core/access/capabilities.dart';
import 'package:stp_employee/core/details/detail_field.dart';
import 'package:stp_employee/core/routing/app_routes.dart';
import 'package:stp_employee/features/notifications/data/notification_mapper.dart';
import 'package:stp_employee/features/notifications/data/notifications_repository_impl.dart';
import 'package:stp_employee/features/notifications/domain/app_notification.dart';
import 'package:stp_employee/features/notifications/domain/notification_catalog.dart';
import 'package:stp_employee/features/notifications/domain/notifications_repository.dart';
import 'package:stp_employee/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:stp_employee/features/notifications/presentation/notification_route.dart';

import '../support/fake_api.dart';
import '../support/fixtures.dart';

class MockNotificationsRepository extends Mock
    implements NotificationsRepository {}

AppNotification notification(String id, {bool read = false}) => AppNotification(
  id: id,
  title: 'عنوان',
  body: 'نص',
  severity: NotificationSeverity.info,
  details: const [],
  createdAt: DateTime.utc(2026),
  requiresAck: false,
  readAt: read ? DateTime.utc(2026) : null,
);

void main() {
  late MockNotificationsRepository repository;
  late StreamController<NotificationEvent> events;

  void givenInbox(
    List<AppNotification> items, {
    int unread = 0,
    int pages = 1,
  }) {
    when(
      () => repository.inbox(
        page: any(named: 'page'),
        group: any(named: 'group'),
        unreadOnly: any(named: 'unreadOnly'),
      ),
    ).thenAnswer(
      (invocation) async => NotificationsPage(
        items: items,
        page: invocation.namedArguments[#page] as int? ?? 1,
        totalPages: pages,
        unread: unread,
      ),
    );
  }

  setUp(() {
    repository = MockNotificationsRepository();
    events = StreamController.broadcast();
    when(repository.events).thenAnswer((_) => events.stream);
    when(() => repository.markRead(any())).thenAnswer((_) async {});
    when(repository.markAllRead).thenAnswer((_) async {});
    givenInbox([notification('1')], unread: 1);
  });

  tearDown(() => events.close());

  test('a live notification lands on top and raises the counter', () async {
    final bloc = NotificationsBloc(repository)
      ..add(const NotificationsStarted());
    await bloc.stream.firstWhere((state) => state.isLoaded);

    events.add(NotificationReceived(notification('2')));
    final state = await bloc.stream.first;

    expect(state.items.first.id, '2');
    expect(state.unread, 2);
    await bloc.close();
  });

  test('opening marks read and lowers the counter at once', () async {
    final bloc = NotificationsBloc(repository)
      ..add(const NotificationsStarted());
    final loaded = await bloc.stream.firstWhere((state) => state.isLoaded);

    bloc.add(NotificationOpened(loaded.items.first));
    final state = await bloc.stream.first;

    expect(state.unread, 0);
    expect(state.items.first.isRead, isTrue);
    verify(() => repository.markRead('1')).called(1);
    await bloc.close();
  });

  test('another device reading updates the counter', () async {
    final bloc = NotificationsBloc(repository)
      ..add(const NotificationsStarted());
    await bloc.stream.firstWhere((state) => state.isLoaded);

    events.add(const NotificationsSynced(unread: 0));

    expect((await bloc.stream.first).unread, 0);
    await bloc.close();
  });

  blocTest<NotificationsBloc, NotificationsState>(
    'going to the background closes the stream',
    build: () => NotificationsBloc(repository),
    act: (bloc) async {
      bloc.add(const NotificationsStarted());
      await Future<void>.delayed(const Duration(milliseconds: 5));
      expect(events.hasListener, isTrue);
      bloc.add(const NotificationsPaused());
      await Future<void>.delayed(const Duration(milliseconds: 5));
    },
    verify: (_) => expect(events.hasListener, isFalse),
  );

  test('a refresh completes even when nothing changed', () async {
    final bloc = NotificationsBloc(repository)
      ..add(const NotificationsStarted());
    await bloc.stream.firstWhere((state) => state.isLoaded);

    final done = Completer<void>();
    bloc.add(NotificationsRefreshed(done: done));

    await done.future.timeout(const Duration(seconds: 1));
    await bloc.close();
  });

  test('marking all read rolls back if the server refuses', () async {
    when(repository.markAllRead).thenThrow(const NetworkFailure());
    final bloc = NotificationsBloc(repository)
      ..add(const NotificationsStarted());
    await bloc.stream.firstWhere((state) => state.isLoaded);

    bloc.add(const NotificationsAllRead());
    final rolledBack = await bloc.stream.firstWhere(
      (state) => state.failure != null,
    );

    expect(rolledBack.unread, 1);
    await bloc.close();
  });

  test('loads the next page once and appends it', () async {
    givenInbox([notification('1')], unread: 1, pages: 2);
    final bloc = NotificationsBloc(repository)
      ..add(const NotificationsStarted());
    await bloc.stream.firstWhere((state) => state.isLoaded);

    bloc
      ..add(const NotificationsMoreRequested())
      ..add(const NotificationsMoreRequested());
    final state = await bloc.stream.firstWhere(
      (state) => state.page == 2 && !state.isLoadingMore,
    );

    expect(state.items, hasLength(2));
    expect(state.hasMore, isFalse);
    await bloc.close();
  });

  test('the mapper reads an inbox item from the server', () {
    final item = notificationFromJson({
      'id': '1',
      'title': 'تم اعتماد إجازتك',
      'body': 'من 1 إلى 3',
      'severity': 'success',
      'details': [
        {'label': 'المبلغ', 'value': 1500, 'format': 'money'},
      ],
      'requiresAck': true,
      'createdAt': '2026-10-31T10:00:00.000Z',
      'readAt': null,
      'acknowledgedAt': null,
      'sender': {'id': 'u', 'name': 'الإدارة'},
    });

    expect(item.severity, NotificationSeverity.success);
    expect(item.details.single.format, DetailFormat.money);
    expect(item.details.single.value, '1500');
    expect(item.needsAck, isTrue);
    expect(item.senderName, 'الإدارة');
  });

  test('a live message has its attachments without links yet', () {
    final item = notificationFromJson({
      'id': '1',
      'title': 'تعميم',
      'body': 'مرفق',
      'attachments': [
        {
          'id': 'f',
          'name': 'a.pdf',
          'mimeType': 'application/pdf',
          'url': null,
        },
      ],
      'link': '/dashboard/requests?open=leave:l1',
    });
    expect(item.hasUnresolvedFiles, isTrue);
    expect(item.copyWith(readAt: DateTime.utc(2026)).attachments, isNotEmpty);
    expect(item.copyWith(readAt: DateTime.utc(2026)).link, item.link);
  });

  group('the live stream', () {
    late int connections;
    // يُغلق مع الاتصال الذي يخصه
    // ignore: close_sinks
    late StreamController<Uint8List> body;

    NotificationsRepositoryImpl build() {
      connections = 0;
      return NotificationsRepositoryImpl(
        fakeApi(
          FakeAdapter((_) {
            connections++;
            // ignore: close_sinks
            body = StreamController<Uint8List>();
            return ResponseBody(body.stream, 200);
          }),
        ),
      );
    }

    void send(String id) => body.add(
      utf8.encode(
        'event: notification\ndata: {"id":"$id","title":"t","body":"b"}\n\n',
      ),
    );

    test('closing it does not wait for the next event', () async {
      final events = <NotificationEvent>[];
      final subscription = build().events().listen(events.add);
      await pumpEventQueue();
      send('1');
      await pumpEventQueue();
      expect(events, hasLength(1));

      // كان يعلّق هنا حتى يصل حدث جديد، فلا يُعاد الاتصال بعد العودة من الخلفية
      await subscription.cancel().timeout(const Duration(seconds: 1));
    });

    test('back from the background, notifications arrive again', () async {
      final live = build();
      when(repository.events).thenAnswer((_) => live.events());
      final bloc = NotificationsBloc(repository)
        ..add(const NotificationsStarted());
      await bloc.stream.firstWhere((state) => state.isLoaded);
      await pumpEventQueue();

      bloc.add(const NotificationsPaused());
      await pumpEventQueue();
      bloc.add(const NotificationsResumed());
      await pumpEventQueue();
      expect(connections, 2);

      send('live');
      final state = await bloc.stream
          .firstWhere((state) => state.items.first.id == 'live')
          .timeout(const Duration(seconds: 1));
      expect(state.items, hasLength(2));
      await bloc.close().timeout(const Duration(seconds: 1));
    });
  });

  group('where a notification opens', () {
    final employee = Capabilities(sessionFor(employeeId: 'e1'));
    final owner = Capabilities(sessionFor(isSuperAdmin: true));

    test('a request opens itself, whatever its type', () {
      for (final kind in ['leave', 'advance', 'loan', 'resignation', 'bonus']) {
        expect(
          routeOfLink('/dashboard/requests?open=$kind:id-1', employee),
          AppRoutes.request(kind, 'id-1'),
        );
      }
    });

    test('a broken or unknown link opens nothing', () {
      expect(routeOfLink(null, owner), isNull);
      expect(routeOfLink('/dashboard/requests', owner), isNull);
      expect(routeOfLink('/dashboard/requests?open=leave', owner), isNull);
      expect(routeOfLink('/dashboard/requests?open=trip:1', owner), isNull);
      expect(routeOfLink('/dashboard/subscription', owner), isNull);
    });

    test('a page outside the permissions is not offered', () {
      const transfer = '/dashboard/inventory/transfers?open=t1';
      expect(routeOfLink(transfer, employee), isNull);
      expect(routeOfLink(transfer, owner), AppRoutes.transfer('t1'));
      expect(routeOfLink('/dashboard/employees/e9', employee), isNull);
      expect(
        routeOfLink('/dashboard/employees/e9?tab=contract', owner),
        AppRoutes.employee('e9'),
      );
      expect(
        routeOfLink('/dashboard?org=e9#org-chart', owner),
        AppRoutes.employee('e9'),
      );
    });

    test('own pages', () {
      expect(
        routeOfLink('/dashboard/profile?tab=contract', employee),
        AppRoutes.profile,
      );
      expect(
        routeOfLink('/dashboard/profile?tab=payslips', employee),
        AppRoutes.payslips,
      );
      expect(
        routeOfLink('/dashboard/profile?tab=custody', employee),
        AppRoutes.custody,
      );
      // مالك بلا ملف موظف: لا عهد له، فيفتح ملفه
      expect(
        routeOfLink('/dashboard/profile?tab=custody', owner),
        AppRoutes.profile,
      );
      expect(
        routeOfLink('/dashboard/profile?tab=letters', employee),
        AppRoutes.letters,
      );
      expect(
        routeOfLink('/dashboard/profile?tab=reviews', employee),
        AppRoutes.myReviews,
      );
      expect(
        routeOfLink('/dashboard/profile?tab=training', employee),
        AppRoutes.training,
      );
      // باقة بلا إدارة المواهب: إشعار قديم يفتح الملف
      final noTalent = Capabilities(
        sessionFor(employeeId: 'e1'),
        features: const {'employees_module'},
      );
      expect(
        routeOfLink('/dashboard/profile?tab=reviews', noTalent),
        AppRoutes.profile,
      );
      expect(
        routeOfLink('/dashboard/profile?tab=letters', noTalent),
        AppRoutes.letters,
      );
    });
  });

  test('a filter restarts the list and keeps the counter', () async {
    final bloc = NotificationsBloc(repository)
      ..add(const NotificationsStarted());
    await bloc.stream.firstWhere((state) => state.isLoaded);

    bloc.add(const NotificationsFiltered(group: 'requests'));
    final state = await bloc.stream.firstWhere(
      (state) => state.isLoaded && state.group == 'requests',
    );
    expect(state.unread, 1);
    verify(() => repository.inbox(group: 'requests')).called(1);

    // إشعار لحظي من مجموعة أخرى لا يدخل القائمة المفلترة، ويرفع العدّاد
    events.add(NotificationReceived(notification('2')));
    final after = await bloc.stream.firstWhere((state) => state.unread == 2);
    expect(after.items.map((item) => item.id), ['1']);
    await bloc.close();
  });

  test('hiding removes at once, and returns if the server refuses', () async {
    when(() => repository.hide('1')).thenAnswer((_) async {});
    final bloc = NotificationsBloc(repository)
      ..add(const NotificationsStarted());
    await bloc.stream.firstWhere((state) => state.isLoaded);

    bloc.add(NotificationHidden(notification('1')));
    final hidden = await bloc.stream.firstWhere((state) => state.items.isEmpty);
    expect(hidden.unread, 0);

    givenInbox([notification('1')], unread: 1);
    bloc.add(const NotificationsRefreshed());
    await bloc.stream.firstWhere((state) => state.items.isNotEmpty);
    when(() => repository.hide('1')).thenThrow(const NetworkFailure());
    bloc.add(NotificationHidden(notification('1')));
    await bloc.stream.firstWhere((state) => state.failure != null);
    expect(bloc.state.items, hasLength(1));
    await bloc.close();
  });

  test('the catalog offers only what may be muted', () {
    final catalog = NotificationCatalog.fromJson({
      'groups': [
        {'key': 'messages', 'label': 'رسائل الإدارة'},
        {'key': 'requests', 'label': 'الطلبات'},
      ],
      'types': [
        {
          'key': 'manager_message',
          'label': 'رسالة من الإدارة',
          'group': 'messages',
          'mutable': false,
        },
        {
          'key': 'leave_request',
          'label': 'طلب إجازة جديد',
          'group': 'requests',
          'mutable': true,
        },
      ],
    });
    expect(catalog.mutableIn('messages'), isEmpty);
    expect(catalog.mutableIn('requests').single.key, 'leave_request');
  });
}
