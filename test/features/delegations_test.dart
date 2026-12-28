import 'package:flutter_test/flutter_test.dart';
import 'package:stp_employee/features/delegations/domain/delegation.dart';
import 'package:stp_employee/features/requests/domain/request_decision.dart';

Delegation _delegation({String? revokedAt}) => Delegation.fromJson({
  'id': 'd1',
  'mode': 'custom',
  'permissions': ['view_sales', 'view_products'],
  'startDate': '2026-12-01',
  'endDate': '2026-12-05',
  'grantedByName': 'نورة',
  'revokedAt': revokedAt,
  'fromEmployee': {'id': 'e1', 'fullName': 'فهد'},
  'toEmployee': {'id': 'e2', 'fullName': 'يوسف'},
});

void main() {
  test('a delegation runs from its first day to its last', () {
    final item = _delegation();
    DelegationStatus on(int month, int day) =>
        item.statusOn(DateTime.utc(2026, month, day));

    expect(on(11, 30), DelegationStatus.upcoming);
    expect(on(12, 1), DelegationStatus.running);
    expect(on(12, 5), DelegationStatus.running);
    expect(on(12, 6), DelegationStatus.ended);
    expect(item.mode, SubstituteMode.custom);
    expect(item.permissionsCount, 2);
  });

  test('a revoked one is over whatever the date', () {
    final item = _delegation(revokedAt: '2026-12-02T08:00:00.000Z');
    expect(item.statusOn(DateTime.utc(2026, 12, 3)), DelegationStatus.revoked);
    expect(DelegationStatus.revoked.canRevoke, isFalse);
  });

  SubstituteOptions options(Map<String, dynamic> employee) =>
      SubstituteOptions.fromJson({
        'employee': {'id': 'e1', 'fullName': 'فهد', ...employee},
        'candidates': [
          {
            'id': 'e2',
            'fullName': 'يوسف المطيري',
            'employeeCode': '1002',
            'departmentName': 'المبيعات',
            'hasAccount': true,
            'isManager': false,
            'isTeammate': true,
            'onLeave': false,
          },
        ],
        'permissions': [
          {'name': 'view_sales', 'labelAr': 'عرض المبيعات', 'held': true},
        ],
      });

  test('permissions are copied only from an account with a role', () {
    expect(
      options({
        'hasAccount': true,
        'isSuperAdmin': false,
        'roleName': 'مدير مبيعات',
      }).absentCanBeCopied,
      isTrue,
    );
    expect(
      options({
        'hasAccount': true,
        'isSuperAdmin': true,
        'roleName': 'مالك',
      }).absentCanBeCopied,
      isFalse,
    );
    expect(
      options({'hasAccount': false, 'isSuperAdmin': false}).absentCanBeCopied,
      isFalse,
    );
  });

  test('candidates are found by name, code, or department', () {
    final candidate = options({}).candidates.single;
    expect(candidate.matches('المطيري'), isTrue);
    expect(candidate.matches('1002'), isTrue);
    expect(candidate.matches('المبيعات'), isTrue);
    expect(candidate.matches('المالية'), isFalse);
  });
}
