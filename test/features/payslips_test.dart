import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stp_employee/features/payslips/data/payslips_repository_impl.dart';
import 'package:stp_employee/features/payslips/domain/payslip.dart';
import 'package:stp_employee/features/payslips/presentation/widgets/payslip_tax_card.dart';
import 'package:timezone/data/latest_10y.dart' as timezones;

import '../support/fake_api.dart';

PayslipTax _tax({
  String category = 'main',
  String tax = '946.66',
  String carried = '0',
}) => PayslipTax(
  name: 'ضريبة كسب العمل',
  category: category,
  base: Decimal.fromInt(8900),
  exemption: Decimal.fromInt(20000),
  annualNet: Decimal.fromInt(86800),
  annualTax: Decimal.fromInt(11360),
  dueToDate: Decimal.parse('1893.33'),
  withheldBefore: Decimal.parse('946.67'),
  tax: Decimal.parse(tax),
  carried: Decimal.parse(carried),
  isFirstMonth: false,
);

void main() {
  Future<void> showCard(WidgetTester tester, PayslipTax tax) =>
      tester.pumpWidget(
        MaterialApp(
          theme: StbTheme.dark,
          home: CompanyFormatScope(
            format: CompanyFormat(),
            child: Scaffold(
              body: SingleChildScrollView(child: PayslipTaxCard(tax: tax)),
            ),
          ),
        ),
      );

  testWidgets('the tax card walks from the base to the month', (tester) async {
    await showCard(tester, _tax());

    expect(find.text('المستحق من أول السنة'), findsOneWidget);
    expect(find.text('خُصم قبل هذا الشهر'), findsOneWidget);
    expect(find.text('ضريبة هذا الشهر'), findsOneWidget);
  });

  testWidgets('a refund reads as money returned, never as a minus', (
    tester,
  ) async {
    await showCard(tester, _tax(tax: '-120'));

    expect(find.text('رُدّ إليك هذا الشهر'), findsOneWidget);
    expect(find.textContaining('-120'), findsNothing);
  });

  testWidgets('an exempt employee sees why, with no brackets', (tester) async {
    await showCard(tester, _tax(category: 'exempt', tax: '0'));

    expect(find.text('أنت معفى من ضريبة الرواتب.'), findsOneWidget);
    expect(find.text('ضريبته السنوية'), findsNothing);
  });

  setUpAll(() async {
    timezones.initializeTimeZones();
    await initializeDateFormatting('ar');
  });

  test('the payslip carries the insurance branches of its month', () async {
    final adapter = FakeAdapter(
      (_) => jsonResponse(
        200,
        envelope({
          'id': 'p1',
          'month': 11,
          'year': 2026,
          'netSalary': '9000.000',
          'earnings': <Object>[],
          'deductions': <Object>[],
          'totalEarnings': '10000',
          'totalDeductions': '1000',
          'insuranceName': 'الضمان الاجتماعي',
          'insuranceEmployer': '1425.000',
          'insuranceLines': [
            {
              'key': 'old_age',
              'name': 'الشيخوخة والعجز والوفاة',
              'base': 3733,
              'employeeRate': 6.5,
              'employerRate': 11,
              'employee': 242.645,
              'employer': 410.63,
            },
          ],
        }),
      ),
    );
    final detail = await PayslipsRepositoryImpl(fakeApi(adapter)).detail('p1');

    expect(detail.insuranceName, 'الضمان الاجتماعي');
    expect(detail.insuranceEmployer, Decimal.fromInt(1425));
    expect(detail.insuranceLines.single.employee, Decimal.parse('242.645'));
  });

  test('the payslip explains how its income tax was reached', () async {
    final adapter = FakeAdapter(
      (_) => jsonResponse(
        200,
        envelope({
          'id': 'p1',
          'month': 2,
          'year': 2027,
          'netSalary': '8000',
          'incomeTax': {
            'name': 'ضريبة كسب العمل',
            'category': 'main',
            'days': 30,
            'base': 8900,
            'ytdDays': 60,
            'exemption': 20000,
            'annualNet': 86800,
            'annualTax': 11360,
            'dueToDate': 1893.33,
            'withheldBefore': 946.67,
            'tax': 946.66,
            'carried': 0,
          },
        }),
      ),
    );
    final tax = (await PayslipsRepositoryImpl(
      fakeApi(adapter),
    ).detail('p1')).incomeTax!;

    expect(tax.name, 'ضريبة كسب العمل');
    expect(tax.isFirstMonth, isFalse);
    expect(tax.dueToDate - tax.withheldBefore, tax.tax);
    expect(tax.isExempt, isFalse);
  });

  test('a payslip older than the branches still opens', () async {
    final adapter = FakeAdapter(
      (_) => jsonResponse(
        200,
        envelope({'id': 'p1', 'month': 1, 'year': 2026, 'netSalary': '5000'}),
      ),
    );
    final detail = await PayslipsRepositoryImpl(fakeApi(adapter)).detail('p1');

    expect(detail.insuranceLines, isEmpty);
    expect(detail.insuranceEmployer, Decimal.zero);
    expect(detail.incomeTax, isNull);
  });
}
