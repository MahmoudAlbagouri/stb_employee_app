import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stp_employee/core/access/capabilities.dart';
import 'package:stp_employee/features/approvals/data/approvals_repository_impl.dart';
import 'package:stp_employee/features/approvals/domain/approvals_repository.dart';
import 'package:stp_employee/features/approvals/presentation/cubit/approvals_cubit.dart';
import 'package:stp_employee/features/approvals/presentation/widgets/approval_card.dart';
import 'package:stp_employee/features/requests/data/requests_repository_impl.dart';
import 'package:stp_employee/features/requests/domain/request_decision.dart';
import 'package:stp_employee/features/requests/domain/request_item.dart';
import 'package:timezone/data/latest_10y.dart' as timezones;

import '../support/fake_api.dart';
import '../support/fixtures.dart';

class _FakeRepository implements ApprovalsRepository {
  Completer<void>? gate;
  Object? failure;
  final decisions = <RequestDecision>[];

  @override
  Future<List<RequestItem>> pending(Capabilities capabilities) async =>
      const [];

  @override
  Future<void> decide(RequestItem item, RequestDecision decision) async {
    decisions.add(decision);
    await gate?.future;
    final error = failure;
    if (error != null) throw error;
  }
}

RequestItem _item(String id) => RequestItem(
  id: id,
  kind: RequestKind.advance,
  status: RequestStatus.pending,
  employee: RequestEmployee(id: 'e$id', name: 'موظف $id'),
  amount: Decimal.fromInt(1500),
  startDate: DateTime(2026, 11),
);

void main() {
  late _FakeRepository repository;
  late ApprovalsCubit cubit;
  late ValueNotifier<bool> listVisible;

  setUpAll(() async {
    timezones.initializeTimeZones();
    await initializeDateFormatting('ar');
  });

  setUp(() {
    repository = _FakeRepository();
    cubit = ApprovalsCubit(repository, () => null)
      ..replace([_item('a'), _item('b')]);
    listVisible = ValueNotifier(true);
  });

  tearDown(() async {
    listVisible.dispose();
    await cubit.close();
  });

  Widget app({bool reduceMotion = false}) => MaterialApp(
    theme: StbTheme.light,
    home: CompanyFormatScope(
      format: CompanyFormat(),
      child: BlocProvider.value(
        value: cubit,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: listVisible,
              builder: (_, visible, _) => visible
                  ? BlocBuilder<
                      ApprovalsCubit,
                      ResourceState<List<RequestItem>>
                    >(
                      builder: (_, state) => ListView(
                        children: [
                          for (final item
                              in state.dataOrNull ?? const <RequestItem>[])
                            ApprovalCard(key: ValueKey(item.id), item: item),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    ),
  );

  /// يضغط اعتماد في الكارت الأول، ثم يؤكد من نافذة القرار.
  Future<void> approveFirst(WidgetTester tester) async {
    await tester.tap(find.text('اعتماد').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('اعتماد').last);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a decided request stays until its exit ends', (tester) async {
    await tester.pumpWidget(app());

    await approveFirst(tester);
    expect(cubit.pendingCount, 2);

    await tester.pumpAndSettle();
    expect(cubit.pendingCount, 1);
    expect(cubit.state.dataOrNull!.single.id, 'b');
  });

  testWidgets('a rejection carries its reason and the note', (tester) async {
    tester.view
      ..physicalSize = const Size(800, 2000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(reduceMotion: true));

    await tester.tap(find.text('رفض').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('الرصيد أو السقف لا يسمح'));
    await tester.enterText(find.byType(TextFormField), '  بعد تسوية القديم  ');
    await tester.pump();
    await tester.tap(find.text('رفض').last);
    await tester.pumpAndSettle();

    final decision = repository.decisions.single;
    expect(decision.approve, isFalse);
    expect(decision.reason, RejectReason.balance);
    expect(decision.notes, 'بعد تسوية القديم');
  });

  testWidgets('closing the decision sheet decides nothing', (tester) async {
    await tester.pumpWidget(app());

    await tester.tap(find.text('اعتماد').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    expect(repository.decisions, isEmpty);
    expect(cubit.pendingCount, 2);
  });

  testWidgets('reduced motion removes the request at once', (tester) async {
    await tester.pumpWidget(app(reduceMotion: true));

    await approveFirst(tester);

    expect(cubit.pendingCount, 1);
  });

  testWidgets('a failed decision keeps the card', (tester) async {
    repository.failure = StateError('refused');
    await tester.pumpWidget(app());

    await approveFirst(tester);
    await tester.pumpAndSettle();

    expect(cubit.pendingCount, 2);
    expect(find.text('موظف a'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('a card torn down mid-exit still leaves the list', (
    tester,
  ) async {
    await tester.pumpWidget(app());

    await approveFirst(tester);
    expect(cubit.pendingCount, 2);

    listVisible.value = false;
    await tester.pump();

    expect(cubit.pendingCount, 1);
  });

  testWidgets('a decision landing after the card is gone still counts', (
    tester,
  ) async {
    repository.gate = Completer<void>();
    await tester.pumpWidget(app());

    await approveFirst(tester);
    listVisible.value = false;
    await tester.pump();
    expect(cubit.pendingCount, 2);

    repository.gate!.complete();
    await tester.pump();

    expect(cubit.pendingCount, 1);
  });

  test('removing after the session closed the cubit is harmless', () async {
    final closed = ApprovalsCubit(repository, () => null)
      ..replace([_item('a')]);
    await closed.close();

    expect(() => closed.remove(_item('a')), returnsNormally);
  });

  group('what awaits the decision', () {
    late FakeAdapter adapter;

    ApprovalsRepositoryImpl build() {
      adapter = FakeAdapter((options) {
        if (options.path == '/bonuses') {
          return jsonResponse(
            200,
            envelope([
              {
                'id': 'b1',
                'status': 'pending',
                'amount': '500.000',
                'payoutDate': '2026-11-30',
                'createdAt': '2026-11-01T08:00:00.000Z',
                'employee': {'id': 'e1', 'fullName': 'علي'},
              },
              {'id': 'b2', 'status': 'approved', 'amount': '1'},
            ]),
          );
        }
        return jsonResponse(
          200,
          envelope({
            'data': [
              {
                'type': 'leave',
                'id': 'l1',
                'status': 'pending',
                'createdAt': '2026-11-20T08:00:00.000Z',
                'employee': {'id': 'e2', 'fullName': 'سارة'},
              },
            ],
            'total': 1,
            'page': 1,
            'totalPages': 1,
          }),
        );
      });
      final api = fakeApi(adapter);
      return ApprovalsRepositoryImpl(api, RequestsRepositoryImpl(api));
    }

    test('a hierarchy manager without permissions has an inbox', () async {
      final repository = build();
      final items = await repository.pending(
        Capabilities(sessionFor(employeeId: 'e9'), teamSize: 3),
      );
      expect(items.map((item) => item.id), ['l1']);
      expect(adapter.requests.map((r) => r.path), ['/requests/inbox']);
    });

    test('the owner also gets pending bonuses, oldest first', () async {
      final repository = build();
      final items = await repository.pending(
        Capabilities(sessionFor(isSuperAdmin: true)),
      );
      expect(items.map((item) => item.id), ['b1', 'l1']);

      await repository.decide(
        items.first,
        const RequestDecision(approve: true),
      );
      expect(adapter.requests.last.path, '/bonuses/b1/status');
    });

    test('an employee with no team and no permission asks nothing', () async {
      final repository = build();
      expect(
        await repository.pending(Capabilities(sessionFor(employeeId: 'e9'))),
        isEmpty,
      );
      expect(adapter.requests, isEmpty);
    });
  });
}
