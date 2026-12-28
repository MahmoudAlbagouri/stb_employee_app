import 'package:dio/dio.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/network/access_sync.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/network/auth_interceptor.dart';
import 'package:stb_core/network/token_refresher.dart';
import 'package:stb_core/session/session_manager.dart';
import 'package:stb_core/utils/json.dart';
import 'package:stp_employee/core/access/capabilities.dart';
import 'package:stp_employee/features/auth/data/auth_repository_impl.dart';

import '../support/fixtures.dart';

const liveApi = String.fromEnvironment('LIVE_API');
const liveOwner = String.fromEnvironment('LIVE_OWNER');
const livePassword = String.fromEnvironment('LIVE_PASSWORD');

/// نفس تركيب `injector.dart`، لمستخدم واحد.
class LiveClient {
  LiveClient() {
    // ignore: avoid_redundant_argument_values
    final options = BaseOptions(baseUrl: liveApi);
    sessions = SessionManager(MemoryTokenStorage());
    final dio = Dio(options);
    dio.interceptors.add(
      AuthInterceptor(sessions, TokenRefresher(sessions, Dio(options)), dio),
    );
    api = ApiClient(dio);
    auth = AuthRepositoryImpl(
      api,
      sessions,
      AccessSync(sessions, api)..start(),
    );
  }

  late final SessionManager sessions;
  late final ApiClient api;
  late final AuthRepositoryImpl auth;

  Future<void> login(String email, String password) async {
    await auth.login(email: email, password: password);
    // مستخدم جديد: الإقرار يحجب باقي المسارات حتى يوافق
    if (!sessions.current!.isDisclaimerAccepted) await auth.acceptDisclaimer();
  }

  Future<Capabilities> capabilities() async => Capabilities(
    sessions.current!,
    features: await auth.planFeatures(),
    teamSize: await auth.teamSize() ?? 0,
  );
}

/// ما يحتاجه الاختبار على أي شركة: مدير، وموظفة تحته، وفرع مضبوط موقعه، ومسير
/// مصروف. يضيف للشركة ولا يحذف منها: لا يُشغَّل على الإنتاج.
class LiveCompany {
  LiveCompany(this.owner);

  final LiveClient owner;
  final manager = LiveClient();
  final employee = LiveClient();

  final _run = DateTime.now().millisecondsSinceEpoch;

  late final String managerName = 'مدير العقد $_run';
  late final String employeeName = 'سارة العقد $_run';
  late String managerId;
  late String employeeId;

  Future<void> prepare() async {
    final api = owner.api;
    final permissions = await _list('/permissions');
    final self = [
      for (final row in permissions)
        if (const {
          'request_leave_self',
          'request_advance_self',
          'request_loan_self',
          'request_resignation_self',
          'view_notifications',
          'delete_notification',
        }.contains(row.str('name')))
          row.str('id'),
    ];
    final branches = await _list('/branches');
    final branchId = branches.first.str('id');
    await api.patch(
      '/branches/$branchId',
      body: {
        'latitude': 24.7136,
        'longitude': 46.6753,
        'punchRadiusMeters': 200,
      },
    );

    managerId = await _onboard('manager', managerName, branchId, self);
    employeeId = await _onboard(
      'sara',
      employeeName,
      branchId,
      self,
      managerId: managerId,
    );
    await api.patch(
      '/employees/$employeeId',
      body: {'mobilePunchEnabled': true},
    );
    await api.post(
      '/leaves/balance',
      body: {
        'employeeId': employeeId,
        'year': DateTime.now().year,
        'amount': 30,
      },
    );
    await _payroll();
    await manager.login('manager.$_run@contract.test', 'Contract@12345');
    await employee.login('sara.$_run@contract.test', 'Contract@12345');
  }

  Future<String> _onboard(
    String key,
    String name,
    String branchId,
    List<String> permissionIds, {
    String? managerId,
  }) async {
    final json = await owner.api.postMap(
      '/employees/onboard',
      body: {
        'fullName': name,
        'nationalityType': 'saudi',
        'phone': '05${_run % 100000000}',
        'nationalId': '1${(_run + key.length) % 1000000000}'.padRight(10, '0'),
        'jobTitle': 'أخصائية',
        'branchId': branchId,
        'managerId': ?managerId,
        'salary': {
          'basicSalary': 7000,
          'housingAllowance': 2500,
          'transportAllowance': 1000,
          'paymentMethod': 'CASH',
        },
        'contract': {
          'contractType': 'دائم',
          'startDate': '2023-03-01',
          'annualLeaveDays': 30,
        },
        'user': {
          'username': '$key$_run',
          'email': '$key.$_run@contract.test',
          'password': 'Contract@12345',
          'roleName': 'دور $key $_run',
          'permissionIds': permissionIds,
        },
      },
    );
    return (json.mapOrNull('employee') ?? json).str('id');
  }

  /// أول شهر بلا مسير: يُعدّ ويُصرف، فتكون للموظفة قسيمة
  Future<void> _payroll() async {
    for (var index = 0; index < 24; index++) {
      final (year, month) = (2024 + index ~/ 12, index % 12 + 1);
      try {
        final run = await owner.api.postMap('/payroll/generate/$month/$year');
        final id = (run.mapOrNull('payroll') ?? run).str('id');
        await owner.api.patch('/payroll/$id/disburse');
        return;
      } on ApiFailure {
        continue;
      }
    }
  }

  Future<List<JsonMap>> _list(String path) async {
    final data = await owner.api.request('GET', path);
    final rows = data is Map ? data['data'] : data;
    return (rows as List<Object?>)
        .cast<Map<Object?, Object?>>()
        .map((row) => row.cast<String, dynamic>())
        .toList();
  }
}
