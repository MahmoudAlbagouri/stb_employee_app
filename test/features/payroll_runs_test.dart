import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stp_employee/core/access/capabilities.dart';
import 'package:stp_employee/core/device/device_auth.dart';
import 'package:stp_employee/features/payroll_runs/data/payroll_runs_repository_impl.dart';
import 'package:stp_employee/features/payroll_runs/domain/payroll_review.dart';
import 'package:stp_employee/features/payroll_runs/domain/payroll_run.dart';
import 'package:stp_employee/features/payroll_runs/presentation/pages/payroll_run_page.dart';
import 'package:timezone/data/latest_10y.dart' as timezones;

import '../support/fixtures.dart';

class _Repository implements PayrollRunsRepository {
  var disbursed = 0;
  var paid = false;

  @override
  Future<PayrollRunDetail> run(String id) async => PayrollRunDetail(
    run: PayrollRun(
      id: id,
      month: 10,
      year: 2026,
      totalNet: Decimal.fromInt(42000),
      totalDeductions: Decimal.zero,
      employees: 4,
      isDisbursed: paid,
    ),
    lines: const [],
  );

  @override
  Future<PayrollReview> review(String id) async => const PayrollReview(
    issues: [
      PayrollIssue(
        name: 'سالم',
        detail: 'لا راتب مسجل له',
        severity: IssueSeverity.danger,
      ),
    ],
  );

  @override
  Future<void> disburse(String id) async {
    disbursed += 1;
    paid = true;
  }

  @override
  Future<List<PayrollRun>> runs() async => const [];

  @override
  Future<String> prepare({required int month, required int year}) async => id;

  @override
  Future<void> deleteDraft(String id) async {}

  static const id = 'p1';
}

class _DeviceAuth implements DeviceAuth {
  _DeviceAuth(this.answer);

  final bool answer;
  var asked = 0;

  @override
  Future<bool> confirm(String reason) async {
    asked += 1;
    return answer;
  }
}

void main() {
  late _Repository repository;

  setUpAll(() async {
    timezones.initializeTimeZones();
    await initializeDateFormatting('ar');
  });

  setUp(() {
    repository = _Repository();
    getIt.registerSingleton<PayrollRunsRepository>(repository);
  });

  tearDown(getIt.reset);

  Future<void> openDraft(WidgetTester tester, _DeviceAuth auth) async {
    getIt.registerSingleton<DeviceAuth>(auth);
    await tester.pumpWidget(
      MaterialApp(
        theme: StbTheme.dark,
        home: CompanyFormatScope(
          format: CompanyFormat(),
          child: RepositoryProvider.value(
            value: Capabilities(sessionFor(isSuperAdmin: true)),
            child: const PayrollRunPage(id: _Repository.id),
          ),
        ),
      ),
    );
    // المسودة تنبض بلا نهاية: إطارات بمدة بدل انتظار الاستقرار
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> disburse(WidgetTester tester) async {
    await tester.ensureVisible(find.text('تأكيد الصرف'));
    await tester.pump();
    await tester.tap(find.text('تأكيد الصرف'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    // زر التأكيد في النافذة السفلية، فوق زر الصفحة
    await tester.tap(find.text('تأكيد الصرف').last);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('nothing is paid when the phone owner is not verified', (
    tester,
  ) async {
    final auth = _DeviceAuth(false);
    await openDraft(tester, auth);

    await disburse(tester);

    expect(auth.asked, 1);
    expect(repository.disbursed, 0);
    expect(find.text('لم يُتحقق من هويتك، فلم يُصرف'), findsOneWidget);
  });

  testWidgets('a verified owner pays the run once', (tester) async {
    final auth = _DeviceAuth(true);
    await openDraft(tester, auth);

    await disburse(tester);

    expect(repository.disbursed, 1);
    // بعد الصرف لا زر صرف ولا حذف
    expect(find.text('تأكيد الصرف'), findsNothing);
    expect(find.text('حذف المسودة لإعادة إعدادها'), findsNothing);
  });

  testWidgets('what needs a look is shown, and named before paying', (
    tester,
  ) async {
    await openDraft(tester, _DeviceAuth(false));

    expect(find.text('سالم'), findsOneWidget);
    expect(find.text('لا راتب مسجل له'), findsOneWidget);

    await tester.ensureVisible(find.text('تأكيد الصرف'));
    await tester.pump();
    await tester.tap(find.text('تأكيد الصرف'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('يحتاج حلاً قبل الصرف'), findsOneWidget);
    expect(repository.disbursed, 0);
  });

  test('the review compares with last month', () {
    final review = parsePayrollReview(const {
      'previous': {'month': 9, 'year': 2026, 'net': 1000, 'count': 2},
      'net': 1250.5,
      'changes': [
        {
          'name': 'علي',
          'kind': 'up',
          'difference': 250.5,
          'reasons': [
            {'label': 'المكافآت', 'amount': 250.5},
          ],
        },
        {'name': 'منى', 'kind': 'left', 'difference': -500, 'reasons': []},
      ],
      'issues': [
        {'name': 'علي', 'severity': 'warning', 'detail': 'بلا حساب'},
      ],
      'outside': [
        {'name': 'سالم'},
      ],
      'pending': {'leaves': 1, 'bonuses': 2, 'deductions': 0},
    });
    expect(review.difference, Decimal.parse('250.5'));
    expect(review.changes.first.reasons, ['المكافآت']);
    expect(review.changes.last.kind, PayrollChangeKind.left);
    expect(review.blockers, 0);
    expect(review.outside, ['سالم']);
    expect(review.pendingRequests, 3);
    expect(parsePayrollReview(const {}).difference, isNull);
  });
}
