import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/paged_cubit.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stp_employee/core/details/detail_field.dart';
import 'package:stp_employee/features/requests/data/requests_mapper.dart';
import 'package:stp_employee/features/requests/data/requests_repository_impl.dart';
import 'package:stp_employee/features/requests/domain/attendance_request.dart';
import 'package:stp_employee/features/requests/domain/leave_types.dart';
import 'package:stp_employee/features/requests/domain/request_decision.dart';
import 'package:stp_employee/features/requests/domain/request_detail.dart';
import 'package:stp_employee/features/requests/domain/request_item.dart';
import 'package:stp_employee/features/requests/domain/request_rules.dart';
import 'package:stp_employee/features/requests/domain/requests_filter.dart';
import 'package:stp_employee/features/requests/presentation/cubit/requests_list_cubit.dart';
import 'package:stp_employee/features/requests/presentation/widgets/approval_timeline.dart';
import 'package:timezone/data/latest_10y.dart' as timezones;

import '../support/fake_api.dart';

Map<String, dynamic> _row(String type, Map<String, dynamic> fields) => {
  'type': type,
  'id': '$type-1',
  'status': 'pending',
  'createdAt': '2026-11-20T10:00:00.000Z',
  'amount': null,
  'startDate': null,
  'endDate': null,
  'detail': null,
  'count': null,
  'awaiting': 'نورة القحطاني',
  'employee': {
    'id': 'e1',
    'fullName': 'علي العنزي',
    'employeeCode': '1001',
    'jobTitle': 'مندوب',
    'departmentName': 'المبيعات',
  },
  ...fields,
};

Map<String, dynamic> _detail(Map<String, dynamic> fields) => {
  'type': 'leave',
  'id': 'l1',
  'status': 'pending',
  'createdAt': '2026-11-20T10:00:00.000Z',
  'reason': 'سفر',
  'fields': [
    {'label': 'من', 'value': '2026-12-01', 'format': 'date'},
    {'label': 'المدة', 'value': '3 يوم'},
  ],
  'employee': {'id': 'e1', 'fullName': 'علي', 'managerName': 'يوسف'},
  'attachments': [
    {
      'id': 'f1',
      'name': 'تقرير.pdf',
      'mimeType': 'application/pdf',
      'size': 2048,
      'url': 'https://api.test/files/f1/x?sig=1',
    },
  ],
  'substitute': null,
  'steps': <Object>[],
  'approvalMode': 'single',
  'decision': {
    'allowed': true,
    'capacity': 'substitute',
    'onBehalfOf': 'فهد',
    'reopen': false,
  },
  'period': {'from': '2026-12-01', 'to': '2026-12-03'},
  ...fields,
};

LoanLimits _limits({String room = '1000', String available = '5000'}) =>
    LoanLimits.fromJson({
      'eosAccrued': 9000,
      'outstanding': 4000,
      'available': available,
      'enforced': true,
      'debtPercent': 25,
      'monthlyCap': 2500,
      'monthlyRoom': room,
      'minAmount': 500,
      'minInstallments': 2,
    });

void main() {
  setUpAll(() async {
    timezones.initializeTimeZones();
    await initializeDateFormatting('ar');
  });

  group('rows of the request center', () {
    test('every type reads its own fields', () {
      final leave = requestFromJson(
        _row('leave', {
          'startDate': '2026-12-01',
          'endDate': '2026-12-03',
          'detail': 'سنوية',
        }),
      );
      expect(leave.kind, RequestKind.leave);
      expect(leave.days, 3);
      expect(leave.detail, 'سنوية');
      expect(leave.awaiting, 'نورة القحطاني');
      expect(leave.employee.subtitle, 'مندوب · المبيعات');

      final loan = requestFromJson(
        _row('loan', {'amount': 6000, 'count': 12, 'startDate': '2027-01-01'}),
      );
      expect(loan.amount, Decimal.fromInt(6000));
      expect(loan.installmentsCount, 12);

      final resignation = requestFromJson(
        _row('resignation', {'endDate': '2026-12-31', 'status': 'cancelled'}),
      );
      expect(resignation.status, RequestStatus.cancelled);
      expect(resignation.endDate, DateTime.utc(2026, 12, 31));

      // الحضور: النوع في detail والدقائق في count
      final permission = requestFromJson(
        _row('attendance', {
          'startDate': '2026-12-24',
          'endDate': '2026-12-24',
          'detail': 'permission',
          'count': 90,
        }),
      );
      expect(permission.kind, RequestKind.attendance);
      expect(
        AttendanceRequestType.parse(permission.detail),
        AttendanceRequestType.permission,
      );
      expect(permission.installmentsCount, 90);
      expect(AttendanceRequestType.parse('training'), isNull);
    });

    test('an unknown status never crashes the list', () {
      expect(RequestStatus.parse('archived'), RequestStatus.pending);
      expect(RequestKind.parse('training'), isNull);
    });
  });

  group('request detail', () {
    test('carries the decision, the period, and the attachments', () {
      final detail = RequestDetail.fromJson(_detail({}), RequestKind.leave);

      expect(detail.canDecide, isTrue);
      expect(detail.capacity, 'substitute');
      expect(detail.onBehalfOf, 'فهد');
      expect(detail.from, DateTime.utc(2026, 12));
      expect(detail.fields.first.format, DetailFormat.date);
      expect(detail.attachments.single.isImage, isFalse);
      expect(detail.employee.managerName, 'يوسف');
    });

    test('an approved advance is undelivered until the server says so', () {
      RequestDetail advance(List<Map<String, dynamic>> fields) =>
          RequestDetail.fromJson(
            _detail({'status': 'approved', 'fields': fields}),
            RequestKind.advance,
          );
      expect(advance([]).isUnpaidAdvance, isTrue);
      expect(
        advance([
          {'label': 'سُلّمت', 'value': '2026-11-20T10:00:00.000Z'},
        ]).isUnpaidAdvance,
        isFalse,
      );
    });

    test('a step says who decided, in what capacity, and for whom', () {
      final step = ApprovalStep.fromJson({
        'kind': 'manager',
        'status': 'approved',
        'level': 1,
        'approverName': 'فهد',
        'decidedByName': 'يوسف',
        'capacity': 'substitute',
        'onBehalfOf': 'فهد',
        'reasonCode': null,
      });
      expect(step.title, 'المدير المباشر');
      expect(step.who, 'يوسف بصفته بديل عن المدير في إجازته (فهد)');

      final waiting = ApprovalStep.fromJson({
        'kind': 'final',
        'status': 'pending',
      });
      expect(waiting.who, 'بانتظار صاحب صلاحية الاعتماد');

      final skipped = ApprovalStep.fromJson({
        'kind': 'manager',
        'status': 'skipped',
        'level': 2,
        'approverName': 'خالد',
      });
      expect(skipped.title, 'مدير المستوى 2');
      expect(skipped.who, contains('حُسم الطلب قبل دوره'));
    });

    testWidgets(
      'the timeline shows the reason, the note, and who was awaited',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: StbTheme.light,
            home: CompanyFormatScope(
              format: CompanyFormat(timezone: 'Asia/Riyadh'),
              child: Scaffold(
                body: ApprovalTimeline([
                  ApprovalStep.fromJson({
                    'kind': 'manager',
                    'status': 'rejected',
                    'level': 1,
                    'approverName': 'فهد',
                    'decidedByName': 'خالد',
                    'capacity': 'upper_manager',
                    'decidedAt': '2026-11-21T08:00:00.000Z',
                    'notes': 'بعد نهاية المشروع',
                    'reasonCode': 'workload',
                  }),
                ]),
              ),
            ),
          ),
        );
        expect(find.text('كان منتظَراً من فهد'), findsOneWidget);
        expect(find.text('السبب: ضغط عمل في هذه الفترة'), findsOneWidget);
        expect(find.text('«بعد نهاية المشروع»'), findsOneWidget);
      },
    );
  });

  test('names every capacity the server decides with', () {
    expect(capacityLabel('department_head'), 'مدير القسم');
    expect(capacityLabel('upper_manager'), 'مدير أعلى في الهيكل');
    // صفة لا يعرفها التطبيق (سيرفر أحدث) لا تُخفي القرار
    expect(capacityLabel('future_capacity'), 'معتمِد');
  });

  group('decision payload', () {
    test('a rejection sends its reason and never a substitute', () {
      const decision = RequestDecision(
        approve: false,
        notes: 'بعد العيد',
        reason: RejectReason.coverage,
        setsSubstitute: true,
      );
      expect(decision.toJson(), {
        'status': 'rejected',
        'notes': 'بعد العيد',
        'reasonCode': 'coverage',
      });
    });

    test('an untouched substitute is left as in the request', () {
      expect(const RequestDecision(approve: true).toJson(), {
        'status': 'approved',
      });
    });

    test('choosing no substitute is sent explicitly as null', () {
      final json = const RequestDecision(
        approve: true,
        setsSubstitute: true,
      ).toJson();
      expect(json.containsKey('substitute'), isTrue);
      expect(json['substitute'], isNull);
    });

    test('a custom list is sent with its permissions', () {
      const choice = SubstituteChoice(
        employeeId: 'e2',
        name: 'يوسف',
        mode: SubstituteMode.custom,
        permissions: {'view_sales'},
      );
      expect(choice.toJson(), {
        'employeeId': 'e2',
        'mode': 'custom',
        'permissions': ['view_sales'],
      });
      expect(choice.isComplete, isTrue);
      expect(choice.copyWith(permissions: {}).isComplete, isFalse);
      expect(
        choice.copyWith(mode: SubstituteMode.same).toJson(),
        isNot(contains('permissions')),
      );
    });
  });

  group('loan limits', () {
    test('suggest the fewest installments the salary allows', () {
      expect(_limits().installmentsFor(Decimal.fromInt(6000)), 6);
      expect(_limits(room: '999').installmentsFor(Decimal.fromInt(6000)), 7);
      // أقل من الحد الأدنى للأقساط
      expect(_limits().installmentsFor(Decimal.fromInt(500)), 2);
    });

    test('no room means no suggestion', () {
      expect(_limits(room: '0').installmentsFor(Decimal.fromInt(500)), isNull);
    });
  });

  group('repository', () {
    late FakeAdapter adapter;
    late RequestsRepositoryImpl repository;

    Map<String, dynamic> body(int index) =>
        adapter.requests[index].data as Map<String, dynamic>;

    setUp(() {
      adapter = FakeAdapter(
        (options) => jsonResponse(200, envelope(<String, dynamic>{})),
      );
      repository = RequestsRepositoryImpl(fakeApi(adapter));
    });

    test('own and registered requests go to different paths', () async {
      final start = DateTime(2026, 12);
      Future<void> leave({String? employeeId}) => repository.requestLeave(
        LeaveDraft(
          leaveTypeId: 't-annual',
          startDate: start,
          endDate: start,
          attachmentIds: const ['f1'],
        ),
        employeeId: employeeId,
        substitute: const SubstituteChoice(employeeId: 'e2', name: 'يوسف'),
      );
      await leave();
      await leave(employeeId: 'e9');

      expect(adapter.requests[0].path, '/leaves/my-leaves');
      // طلب الموظف لنفسه لا يختار بديلاً
      expect(body(0), {
        'leaveTypeId': 't-annual',
        'startDate': '2026-12-01',
        'endDate': '2026-12-01',
        'attachmentFileIds': ['f1'],
      });
      expect(adapter.requests[1].path, '/leaves/admin/e9');
      expect(body(1)['substitute'], {'employeeId': 'e2', 'mode': 'none'});
    });

    test('filters reach the server as it names them', () async {
      await repository.all(
        const RequestsFilter(
          kind: RequestKind.loan,
          status: RequestStatusFilter.done,
          search: 'علي',
        ),
        2,
      );
      expect(adapter.requests.single.queryParameters, {
        'type': 'loan',
        'status': 'done',
        'search': 'علي',
        'page': 2,
        'limit': 20,
      });
    });

    test('an attendance request sends only its own fields, in UTC', () async {
      await repository.requestAttendance(
        AttendanceRequestDraft(
          type: AttendanceRequestType.correction,
          reasonCode: 'forgot',
          punchTime: DateTime.utc(2026, 12, 24, 5, 30),
          punchType: 'check_in',
        ),
      );
      await repository.requestAttendance(
        AttendanceRequestDraft(
          type: AttendanceRequestType.mission,
          reasonCode: 'client_visit',
          date: DateTime.utc(2026, 12, 28),
          endDate: DateTime.utc(2026, 12, 29),
          note: 'عميل جدة',
        ),
      );
      await repository.cancelAttendance('r7');

      expect(adapter.requests[0].path, '/attendance/me/requests');
      expect(body(0), {
        'type': 'correction',
        'reasonCode': 'forgot',
        'punchTime': '2026-12-24T05:30:00.000Z',
        'punchType': 'check_in',
      });
      expect(body(1), {
        'type': 'mission',
        'reasonCode': 'client_visit',
        'date': '2026-12-28',
        'endDate': '2026-12-29',
        'note': 'عميل جدة',
      });
      expect(adapter.requests[2].path, '/attendance/me/requests/r7/cancel');
    });

    test('reasons arrive per type, and a missing type is empty', () async {
      adapter = FakeAdapter(
        (options) => jsonResponse(
          200,
          envelope({
            'correction': {'forgot': 'نسيت البصمة'},
            'permission': {'personal': 'ظرف شخصي'},
          }),
        ),
      );
      repository = RequestsRepositoryImpl(fakeApi(adapter));

      final reasons = await repository.attendanceReasons();

      expect(adapter.requests.single.path, '/attendance/requests/reasons');
      expect(reasons[AttendanceRequestType.correction], {
        'forgot': 'نسيت البصمة',
      });
      expect(reasons[AttendanceRequestType.overtime], isEmpty);
    });

    test('eligibility of an older server means allowed', () async {
      expect((await repository.eligibility()).eligible, isTrue);
      final blocked = RequestEligibility.fromJson(
        jsonDecode('{"eligible":false,"days":5,"availableFrom":"2026-12-05"}')
            as Map<String, dynamic>,
      );
      expect(blocked.eligible, isFalse);
      expect(blocked.availableFrom, DateTime.utc(2026, 12, 5));
    });
  });

  group('requests list', () {
    Paged<RequestItem> page(int number, int of) => Paged(
      items: [
        requestFromJson(_row('leave', {'id': 'p$number'})),
      ],
      page: number,
      totalPages: of,
      total: of,
    );

    test('pages accumulate, and a new filter starts over', () async {
      final asked = <(RequestsFilter, int)>[];
      final cubit = RequestsListCubit((filter, number) async {
        asked.add((filter, number));
        return page(number, 2);
      });
      await cubit.load();
      await cubit.loadMore();
      await cubit.loadMore();
      expect(cubit.state.dataOrNull!.items.map((i) => i.id), ['p1', 'p2']);

      await cubit.setFilter(cubit.filter.withKind(RequestKind.loan));
      expect(cubit.state.dataOrNull!.items, hasLength(1));
      expect(asked.last.$1.kind, RequestKind.loan);
      expect(asked.map((ask) => ask.$2), [1, 2, 1]);
      await cubit.close();
    });
  });
}
