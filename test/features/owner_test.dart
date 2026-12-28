import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stp_employee/core/access/app_access.dart';
import 'package:stp_employee/core/access/capabilities.dart';
import 'package:stp_employee/features/dashboard/data/dashboard_repository_impl.dart';
import 'package:stp_employee/features/dashboard/domain/dashboard_repository.dart';
import 'package:stp_employee/features/expenses/data/expenses_repository_impl.dart';
import 'package:stp_employee/features/messages/data/messages_repository_impl.dart';
import 'package:stp_employee/features/messages/domain/message.dart';
import 'package:stp_employee/features/payroll_runs/data/payroll_runs_repository_impl.dart';
import 'package:stp_employee/features/transfers/data/transfers_repository_impl.dart';

import '../support/fake_api.dart';
import '../support/fixtures.dart';

/// يرد بـ [data] على كل طلب، ويحفظ الطلبات.
FakeAdapter _replying(Object data) =>
    FakeAdapter((_) => jsonResponse(200, envelope(data)));

Object? _body(FakeAdapter adapter) {
  final data = adapter.requests.last.data;
  return data is String ? jsonDecode(data) : data;
}

void main() {
  group('Capabilities for owners and managers', () {
    Capabilities manager(Set<String> permissions, Set<String> features) =>
        Capabilities(
          sessionFor(employeeId: 'e1', permissions: permissions),
          features: features,
        );

    test('a payroll officer sees runs but cannot delete drafts', () {
      final capabilities = manager(
        {AppPermissions.payrollView, AppPermissions.payrollGenerate},
        {AppFeatures.payroll},
      );

      expect(capabilities.seesPayrollRuns, isTrue);
      expect(capabilities.preparesPayroll, isTrue);
      expect(capabilities.deletesPayrollDrafts, isFalse);
      expect(capabilities.seesManagement, isTrue);
      expect(capabilities.seesDashboard, isTrue);
      expect(capabilities.approvesPurchases, isFalse);
    });

    test('a permission outside the plan shows nothing', () {
      final capabilities = manager(
        {AppPermissions.purchaseView, AppPermissions.purchasePost},
        {AppFeatures.payroll},
      );

      expect(capabilities.approvesPurchases, isFalse);
      expect(capabilities.seesDashboard, isFalse);
    });

    test('a group message needs both create and broadcast', () {
      expect(
        manager({AppPermissions.notificationCreate}, const {}).sendsMessages,
        isFalse,
      );
      expect(
        manager({
          AppPermissions.notificationCreate,
          AppPermissions.notificationBroadcast,
        }, const {}).sendsMessages,
        isTrue,
      );
    });

    test('an employee without management permissions has no tab for it', () {
      final capabilities = manager(
        {AppPermissions.leaveRequestSelf},
        {AppFeatures.leaves},
      );

      expect(capabilities.seesManagement, isFalse);
      expect(capabilities.seesDashboard, isFalse);
    });

    test('the company owner sees everything', () {
      final owner = Capabilities(sessionFor(isSuperAdmin: true));

      expect(owner.seesManagement, isTrue);
      expect(owner.recordsExpenses, isTrue);
      expect(owner.managesUsers, isTrue);
      expect(owner.approvesBonuses, isTrue);
    });
  });

  group('DashboardRepositoryImpl', () {
    test('keeps only the sections the server sent', () async {
      final adapter = _replying({
        'range': {'from': '2026-10-06', 'to': '2026-11-04', 'days': 30},
        'branchId': null,
        'branches': [
          {'id': 'b1', 'name': 'الرئيسي'},
        ],
        'sales': null,
        'purchasing': null,
        'inventory': null,
        'hr': {
          'employees': {'active': 12, 'inactive': 1, 'terminated': 0},
          'departments': [
            {'name': 'المبيعات', 'count': 7},
          ],
          'branches': [],
          'pending': {'leaves': 2, 'advances': 1, 'loans': 0},
          'alerts': {'contractsEnding': 3},
          'payroll': null,
        },
        'attendance': {'present': 9, 'late': 2, 'onLeave': 1, 'absent': 0},
      });
      final overview = await DashboardRepositoryImpl(
        fakeApi(adapter),
      ).overview(const DashboardPeriod.last(30));

      expect(adapter.requests.single.queryParameters, {'days': 30});
      expect(overview.sales, isNull);
      expect(overview.hr!.active, 12);
      expect(overview.hr!.pendingTotal, 3);
      expect(overview.hr!.payroll, isNull);
      expect(overview.attendance!.total, 12);
      expect(overview.isEmpty, isFalse);
    });

    test('a custom period and a branch go as from, to and branchId', () async {
      final adapter = _replying({'range': {}, 'branches': []});
      await DashboardRepositoryImpl(fakeApi(adapter)).overview(
        DashboardPeriod.between(DateTime(2026), DateTime(2026, 3, 31)),
        branchId: 'b2',
      );

      expect(adapter.requests.single.queryParameters, {
        'from': '2026-01-01',
        'to': '2026-03-31',
        'branchId': 'b2',
      });
    });
  });

  group('PayrollRunsRepositoryImpl', () {
    test('sums each line and orders by net, highest first', () async {
      final adapter = _replying({
        'id': 'p1',
        'month': 10,
        'year': 2026,
        'totalNetSalary': '15000.000',
        'isDisbursed': false,
        'items': [
          {
            'employee': {'fullName': 'أ'},
            'basicSalary': '5000',
            'housingAllowance': '1000',
            'netSalary': '4900',
            'insuranceDeduction': '487.5',
            'incomeTax': '110',
            'leviesDeduction': '2.5',
            'loanDeduction': '300',
            'prepaidBonuses': '200',
          },
          {
            'employee': {'fullName': 'ب'},
            'basicSalary': '9000',
            'netSalary': '9500',
            'bonusesAmount': '500',
          },
        ],
      });
      final detail = await PayrollRunsRepositoryImpl(
        fakeApi(adapter),
      ).run('p1');

      expect(detail.run.employees, 2);
      // التأمينات والضريبة من الخصومات، وما استلمه من قبل منفصل عنها
      expect(detail.run.totalDeductions, Decimal.fromInt(900));
      expect(detail.lines.first.employeeName, 'ب');
      expect(detail.lines.last.allowances, Decimal.fromInt(1000));
      expect(detail.lines.last.deductions, Decimal.fromInt(900));
      expect(detail.lines.last.prepaid, Decimal.fromInt(200));
    });

    test('deleting a draft sends DELETE to the run', () async {
      final adapter = _replying(<String, Object>{});
      await PayrollRunsRepositoryImpl(fakeApi(adapter)).deleteDraft('p1');

      expect(adapter.requests.single.method, 'DELETE');
      expect(adapter.requests.single.path, '/payroll/p1');
    });
  });

  test('receiving a transfer in full sends no lines', () async {
    final adapter = _replying(<String, Object>{});
    final repository = TransfersRepositoryImpl(fakeApi(adapter));

    await repository.receive('t1');
    expect(_body(adapter), isEmpty);

    await repository.receive('t1', received: {'p1': 4});
    expect(_body(adapter), {
      'lines': [
        {'productId': 'p1', 'receivedQuantity': 4},
      ],
    });
  });

  test('a message to everyone carries no ids', () async {
    final adapter = _replying({
      'recipients': 40,
      'withoutAccount': {'count': 3, 'sample': []},
    });
    final reach = await MessagesRepositoryImpl(
      fakeApi(adapter),
    ).preview(const MessageAudience(AudienceKind.all, {'ignored'}));

    expect(_body(adapter), {
      'audience': {'kind': 'all'},
    });
    expect(reach.recipients, 40);
    expect(reach.withoutAccount, 3);
  });

  test('expense accounts: postable only, no sub-ledgers, cash first', () async {
    Map<String, Object?> account(
      String id,
      String type, {
      bool group = false,
      bool active = true,
      String? key,
    }) => {
      'id': id,
      'code': id,
      'name': id,
      'type': type,
      'isGroup': group,
      'isActive': active,
      'systemKey': key,
    };
    final adapter = _replying([
      account('5000', 'expense', group: true),
      account('5100', 'expense'),
      account('5200', 'expense', active: false),
      account('1100', 'asset', key: 'bank'),
      account('1110', 'asset', key: 'cash'),
      account('1200', 'asset', key: 'receivables'),
    ]);
    final accounts = await ExpensesRepositoryImpl(fakeApi(adapter)).accounts();

    expect(accounts.expenses.map((a) => a.id), ['5100']);
    expect(accounts.paidFrom.map((a) => a.id), ['1100', '1110']);
    expect(accounts.defaultPaidFrom!.id, '1110');
  });
}
