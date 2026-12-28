import 'package:decimal/decimal.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/payroll_review.dart';
import '../domain/payroll_run.dart';

class PayrollRunsRepositoryImpl implements PayrollRunsRepository {
  const PayrollRunsRepositoryImpl(this._api);

  final ApiClient _api;

  static const _allowances = [
    'housingAllowance',
    'transportAllowance',
    'otherAllowances',
  ];
  static const _additions = [
    'overtimeAmount',
    'bonusesAmount',
    'settlementsAmount',
    'eosAmount',
  ];
  static const _deductions = [
    'insuranceDeduction',
    'incomeTax',
    'leviesDeduction',
    'loanDeduction',
    'advanceDeduction',
    'unpaidLeaveDeduction',
    'absenceDeduction',
    'lateDeduction',
    'otherDeductions',
  ];
  // استلمه الموظف خارج المسير: يخرج من الصافي ولا يُسمى خصماً
  static const _prepaid = [
    'prepaidBonuses',
    'prepaidSettlements',
    'prepaidEos',
    'prepaidAllowances',
  ];

  @override
  Future<List<PayrollRun>> runs() async {
    final rows = await _api.getList('/payroll');
    return rows.map(_run).toList();
  }

  @override
  Future<PayrollRunDetail> run(String id) async {
    final json = await _api.getMap('/payroll/$id');
    final lines = json.mapList('items').map(_line).toList()
      ..sort((a, b) => b.net.compareTo(a.net));
    return PayrollRunDetail(run: _run(json), lines: lines);
  }

  @override
  Future<PayrollReview> review(String id) async =>
      parsePayrollReview(await _api.getMap('/payroll/$id/review'));

  @override
  Future<String> prepare({required int month, required int year}) async {
    final json = await _api.postMap('/payroll/generate/$month/$year');
    return json.str('id');
  }

  @override
  Future<void> disburse(String id) => _api.patch('/payroll/$id/disburse');

  @override
  Future<void> deleteDraft(String id) => _api.delete('/payroll/$id');

  Decimal _sum(JsonMap json, List<String> keys) =>
      keys.fold(Decimal.zero, (sum, key) => sum + json.money(key));

  PayrollRun _run(JsonMap json) {
    final items = json.mapList('items');
    return PayrollRun(
      id: json.str('id'),
      month: json.integer('month'),
      year: json.integer('year'),
      totalNet: json.money('totalNetSalary'),
      totalDeductions: items.fold(
        Decimal.zero,
        (sum, item) => sum + _sum(item, _deductions),
      ),
      employees: items.length,
      isDisbursed: json.flag('isDisbursed'),
      disbursedAt: json.instant('disbursedAt'),
      disbursedBy: json.obj('disbursedBy').strOrNull('username'),
    );
  }

  PayrollLine _line(JsonMap json) {
    final employee = json.obj('employee');
    return PayrollLine(
      employeeName: employee.str('fullName', 'موظف'),
      employeeCode: employee.strOrNull('employeeCode'),
      department: employee.obj('department').strOrNull('name'),
      basic: json.money('basicSalary'),
      allowances: _sum(json, _allowances),
      additions: _sum(json, _additions),
      deductions: _sum(json, _deductions),
      prepaid: _sum(json, _prepaid),
      net: json.money('netSalary'),
      absenceDays: json.integer('absenceDays'),
      lateMinutes: json.integer('lateMinutes'),
    );
  }
}

PayrollReview parsePayrollReview(JsonMap json) {
  final previous = json.mapOrNull('previous');
  final pending = json.obj('pending');
  return PayrollReview(
    previousNet: previous?.money('net'),
    difference: previous == null
        ? null
        : json.money('net') - previous.money('net'),
    changes: [
      for (final change in json.mapList('changes'))
        PayrollChange(
          name: change.str('name', 'موظف'),
          kind: switch (change.str('kind')) {
            'up' => PayrollChangeKind.up,
            'new' => PayrollChangeKind.joined,
            'left' => PayrollChangeKind.left,
            _ => PayrollChangeKind.down,
          },
          difference: change.money('difference'),
          reasons: [
            for (final reason in change.mapList('reasons')) reason.str('label'),
          ],
        ),
    ],
    issues: [
      for (final issue in json.mapList('issues'))
        PayrollIssue(
          name: issue.str('name', 'موظف'),
          detail: issue.str('detail'),
          severity:
              IssueSeverity.values.asNameMap()[issue.str('severity')] ??
              IssueSeverity.info,
        ),
    ],
    outside: [for (final person in json.mapList('outside')) person.str('name')],
    pendingRequests: [
      'leaves',
      'bonuses',
      'deductions',
    ].fold(0, (sum, key) => sum + pending.integer(key)),
  );
}
