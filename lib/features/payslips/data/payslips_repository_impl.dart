import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/payslip.dart';
import '../domain/payslips_repository.dart';

class PayslipsRepositoryImpl implements PayslipsRepository {
  const PayslipsRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<PayslipSummary>> list() async {
    final rows = await _api.getList('/payroll/me');
    return rows.map(_summary).toList();
  }

  @override
  Future<PayslipDetail> detail(String id) async {
    final json = await _api.getMap('/payroll/me/$id');
    return PayslipDetail(
      summary: _summary(json),
      earnings: json.mapList('earnings').map(_line).toList(),
      deductions: json.mapList('deductions').map(_line).toList(),
      totalEarnings: json.money('totalEarnings'),
      totalDeductions: json.money('totalDeductions'),
      absenceDays: json.integer('absenceDays'),
      lateMinutes: json.integer('lateMinutes'),
      overtimeMinutes: json.integer('overtimeMinutes'),
      notes: json.strOrNull('notes'),
      insuranceName: json.str('insuranceName', 'التأمينات'),
      insuranceEmployer: json.money('insuranceEmployer'),
      insuranceLines: json.mapList('insuranceLines').map(_insurance).toList(),
      incomeTax: _tax(json.obj('incomeTax')),
    );
  }

  @override
  Future<List<int>> pdf(String id) => _api.getBytes('/payroll/me/$id/pdf');

  InsuranceLine _insurance(JsonMap json) => InsuranceLine(
    name: json.str('name'),
    base: json.money('base'),
    employeeRate: json.money('employeeRate'),
    employerRate: json.money('employerRate'),
    employee: json.money('employee'),
    employer: json.money('employer'),
  );

  /// قسيمة بلا ضريبة (أو أقدم منها) تصل بلا تفصيل
  PayslipTax? _tax(JsonMap json) => json.isEmpty
      ? null
      : PayslipTax(
          name: json.str('name', 'ضريبة الدخل'),
          category: json.str('category', 'main'),
          base: json.money('base'),
          exemption: json.money('exemption'),
          annualNet: json.money('annualNet'),
          annualTax: json.money('annualTax'),
          dueToDate: json.money('dueToDate'),
          withheldBefore: json.money('withheldBefore'),
          tax: json.money('tax'),
          carried: json.money('carried'),
          isFirstMonth: json.integer('ytdDays') <= json.integer('days'),
        );

  PayslipSummary _summary(JsonMap json) => PayslipSummary(
    id: json.str('id'),
    month: json.integer('month'),
    year: json.integer('year'),
    netSalary: json.money('netSalary'),
    paymentDate: json.day('paymentDate'),
  );

  PayslipLine _line(JsonMap json) =>
      PayslipLine(label: json.str('label'), amount: json.money('amount'));
}
