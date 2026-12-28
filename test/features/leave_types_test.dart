import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stp_employee/features/requests/data/requests_repository_impl.dart';
import 'package:stp_employee/features/requests/domain/leave_types.dart';
import 'package:stp_employee/features/requests/presentation/widgets/leave_fields.dart';

import '../support/fake_api.dart';

Map<String, dynamic> _type(
  String id,
  String kind, {
  bool half = false,
  bool hours = false,
  String countMode = 'calendar',
  int? maxPerRequest,
}) => {
  'id': id,
  'code': kind,
  'name': 'نوع $kind',
  'kind': kind,
  'allowHalfDay': half,
  'allowHours': hours,
  'requiresAttachment': kind == 'sick',
  'countMode': countMode,
  'maxDaysPerRequest': maxPerRequest,
};

void main() {
  group('leave types', () {
    test('parses company types and picks annual first', () {
      final options = LeaveOptions(
        types: [
          LeaveTypeOption.fromJson(_type('t1', 'sick')),
          LeaveTypeOption.fromJson(
            _type('t2', 'annual', half: true, countMode: 'working'),
          ),
        ],
      );
      expect(options.initial?.id, 't2');
      expect(options.types.first.requiresAttachment, isTrue);
      expect(options.types.last.workingDaysOnly, isTrue);
    });

    test('spans follow what the type allows', () {
      final plain = LeaveTypeOption.fromJson(_type('t1', 'sick'));
      final flexible = LeaveTypeOption.fromJson(
        _type('t2', 'annual', half: true, hours: true),
      );
      expect(LeaveSpan.allowedBy(plain), [LeaveSpan.full]);
      expect(LeaveSpan.allowedBy(flexible), LeaveSpan.values);
      expect(LeaveSpan.firstHalf.halfDay, 'first');
      expect(LeaveSpan.hours.halfDay, isNull);
    });

    test('balances keep decimals and unlimited types', () {
      final balance = LeaveTypeBalance.fromJson({
        'leaveTypeId': 't1',
        'usedDays': 2.5,
        'pendingDays': '1.00',
        'remainingDays': null,
        'timesUsed': 1,
        'maxTimes': 1,
        'eligibleFrom': '2028-06-01',
      });
      expect(balance.usedDays, Decimal.parse('2.5'));
      expect(balance.pendingDays, Decimal.one);
      expect(balance.remainingDays, isNull);
      expect(balance.eligibleFrom, DateTime.utc(2028, 6));
      expect(leaveDaysLabel(Decimal.parse('2.5')), '2.5 يوم');
      expect(leaveDaysLabel(Decimal.fromInt(12)), '12 يوماً');
      expect(leaveDaysLabel(Decimal.one), 'يوم واحد');
    });
  });

  group('repository', () {
    test('own options read the self-service types and my balances', () async {
      final adapter = FakeAdapter((options) {
        if (options.path == '/leaves/types') {
          return jsonResponse(200, envelope([_type('t1', 'annual')]));
        }
        return jsonResponse(
          200,
          envelope([
            {
              'leaveTypeId': 't1',
              'usedDays': 3,
              'pendingDays': 0,
              'remainingDays': '17.50',
            },
          ]),
        );
      });
      final options = await RequestsRepositoryImpl(
        fakeApi(adapter),
      ).leaveOptions();

      expect(adapter.requests[0].queryParameters, {'scope': 'self'});
      expect(adapter.requests[1].path, '/leaves/my-balances');
      expect(options.balanceOf('t1')?.remainingDays, Decimal.parse('17.5'));
    });

    test(
      'registering for someone reads all active types; balances are optional',
      () async {
        final adapter = FakeAdapter((options) {
          if (options.path == '/leaves/types') {
            return jsonResponse(200, envelope([_type('t1', 'annual')]));
          }
          return jsonResponse(403, {'message': 'لا تملك الصلاحية'});
        });
        final options = await RequestsRepositoryImpl(
          fakeApi(adapter),
        ).leaveOptions(employeeId: 'e9');

        expect(adapter.requests[0].queryParameters, {'scope': 'active'});
        expect(adapter.requests[1].path, '/leaves/balances/e9');
        expect(options.types, hasLength(1));
        expect(options.balances, isEmpty);
      },
    );

    test('a half day and an hours leave are one day on the server', () async {
      final adapter = FakeAdapter(
        (options) => jsonResponse(200, envelope(<String, dynamic>{})),
      );
      final repository = RequestsRepositoryImpl(fakeApi(adapter));
      final day = DateTime(2026, 12, 3);
      Map<String, dynamic> body(int index) =>
          adapter.requests[index].data as Map<String, dynamic>;

      await repository.requestLeave(
        LeaveDraft(
          leaveTypeId: 't1',
          startDate: day,
          endDate: day.add(const Duration(days: 4)),
          span: LeaveSpan.secondHalf,
        ),
      );
      expect(body(0), {
        'leaveTypeId': 't1',
        'startDate': '2026-12-03',
        'endDate': '2026-12-03',
        'halfDay': 'second',
      });

      await repository.requestLeave(
        LeaveDraft(
          leaveTypeId: 't2',
          startDate: day,
          endDate: day,
          span: LeaveSpan.hours,
          fromTime: DateTime.utc(2026, 12, 3, 5),
          toTime: DateTime.utc(2026, 12, 3, 7),
        ),
      );
      expect(body(1), {
        'leaveTypeId': 't2',
        'startDate': '2026-12-03',
        'endDate': '2026-12-03',
        'fromTime': '2026-12-03T05:00:00.000Z',
        'toTime': '2026-12-03T07:00:00.000Z',
      });
    });
  });
}
