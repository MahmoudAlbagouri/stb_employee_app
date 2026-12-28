import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_theme.dart';
import 'package:stp_employee/core/access/capabilities.dart';
import 'package:stp_employee/features/employees/data/employees_repository_impl.dart';
import 'package:stp_employee/features/employees/domain/employee_file.dart';
import 'package:stp_employee/features/employees/domain/employee_ref.dart';
import 'package:stp_employee/features/employees/presentation/employee_file_page.dart';
import 'package:stp_employee/features/hr_followup/data/hr_followup_repository_impl.dart';
import 'package:stp_employee/features/hr_followup/domain/hr_followup.dart';
import 'package:stp_employee/features/hr_followup/presentation/hr_followup_page.dart';
import 'package:timezone/data/latest_10y.dart' as timezones;

import '../support/fixtures.dart';

const _json = {
  'groups': [
    {
      'kind': 'incomplete_file',
      'total': 1,
      'items': [
        {
          'id': 'e2',
          'employeeId': 'e2',
          'name': 'منى',
          'code': '2',
          'missing': ['القسم', 'رقم الجوال'],
        },
      ],
    },
    {
      'kind': 'residency',
      'total': 1,
      'items': [
        {
          'id': 'e1',
          'employeeId': 'e1',
          'name': 'علي',
          'code': '1',
          'daysLeft': -5,
        },
      ],
    },
    {'kind': 'something_new', 'total': 3, 'items': <Object>[]},
  ],
  'payroll': {'month': 11, 'year': 2026, 'state': 'draft'},
};

final _file = parseEmployeeFile(
  const {
    'id': 'e1',
    'fullName': 'علي',
    'employeeCode': '1',
    'status': 'active',
    'phone': '0500000000',
    'nationalityType': 'saudi',
    'contract': {'contractType': 'دائم', 'endDate': '2028-01-01'},
    'salaries': [
      {
        'basicSalary': '5000.000',
        'housingAllowance': '500.000',
        'transportAllowance': '250.500',
        'totalSalary': '5750.500',
      },
    ],
  },
  const {
    'nationality': {'saudi': 'سعودي'},
  },
);

class _Followups implements HrFollowupRepository {
  @override
  Future<HrFollowup> followup() async =>
      parseFollowup(_json, residency: 'تصريح العمل');
}

class _Employees implements EmployeesRepository {
  @override
  Future<List<EmployeeRef>> active() async => const [];

  @override
  Future<EmployeeFile> file(String id) async => _file;
}

void main() {
  setUpAll(() async {
    timezones.initializeTimeZones();
    await initializeDateFormatting('ar');
  });

  tearDown(getIt.reset);

  Future<void> open(
    WidgetTester tester,
    Widget page,
    Set<String> permissions,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: StbTheme.dark,
        home: CompanyFormatScope(
          format: CompanyFormat(),
          child: RepositoryProvider.value(
            value: Capabilities(sessionFor(permissions: permissions)),
            child: page,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  test('groups follow the app order, and an unknown kind is skipped', () {
    final data = parseFollowup(_json, residency: 'تصريح العمل');
    expect(data.groups, hasLength(2));
    expect(data.of(FollowupSection.dates).single.label, startsWith('تصريح'));
    expect(data.of(FollowupSection.unpaid), isEmpty);
    // مجموعتان والمسير
    expect(data.total, 3);
  });

  test('due labels read naturally', () {
    String? due(int? days) => FollowupItem(
      id: '1',
      employeeId: '1',
      name: '',
      daysLeft: days,
    ).dueLabel;
    expect(due(-5), 'مضى 5 أيام');
    expect(due(0), 'اليوم');
    expect(due(2), 'باقي يومان');
    expect(due(null), isNull);
  });

  testWidgets('names who needs action', (tester) async {
    getIt.registerSingleton<HrFollowupRepository>(_Followups());
    await open(tester, const HrFollowupPage(), {'view_employees'});

    expect(find.text('علي'), findsOneWidget);
    expect(find.text('مضى 5 أيام'), findsOneWidget);
    expect(find.text('القسم، رقم الجوال'), findsOneWidget);
    expect(find.textContaining('جاهز ولم يُصرف'), findsOneWidget);
  });

  testWidgets('the file hides the salary from who may not see it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    getIt.registerSingleton<EmployeesRepository>(_Employees());
    await open(tester, const EmployeeFilePage(id: 'e1'), {'view_employees'});
    expect(find.text('سعودي'), findsOneWidget);
    expect(find.text('الراتب'), findsNothing);
    expect(find.text('العقد'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await open(tester, const EmployeeFilePage(id: 'e1'), {
      'view_employees',
      'view_salaries',
      'view_contracts',
    });
    expect(find.text('الراتب'), findsOneWidget);
    expect(find.text('العقد'), findsOneWidget);
  });

  test('allowances are summed exactly', () {
    expect(_file.salary!.allowances, Decimal.parse('750.5'));
    expect(_file.salary!.total, Decimal.parse('5750.5'));
  });

  test('search ignores letter case and covers the phone', () {
    const person = EmployeeRef(id: '1', name: 'Omar', phone: '0501234567');
    expect(person.matches('omar'), isTrue);
    expect(person.matches('12345'), isTrue);
    expect(person.matches('سعد'), isFalse);
  });

  test('capabilities follow the backend rules', () {
    Capabilities of(Set<String> permissions) =>
        Capabilities(sessionFor(permissions: permissions));
    expect(of({}).seesHrFollowup, isFalse);
    expect(of({'view_contracts'}).seesHrFollowup, isTrue);
    expect(of({'view_contracts'}).seesEmployees, isFalse);
    expect(of({'view_employees'}).seesManagement, isTrue);
  });
}
