import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stb_core/config/app_config.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/network/access_sync.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/network/auth_interceptor.dart';
import 'package:stb_core/network/connectivity_cubit.dart';
import 'package:stb_core/network/token_refresher.dart';
import 'package:stb_core/session/access_snapshot_storage.dart';
import 'package:stb_core/session/session_manager.dart';
import 'package:stb_core/session/token_storage.dart';
import 'package:stb_core/theme/theme_cubit.dart';

import '../../core/device/app_lock.dart';
import '../../core/device/device_auth.dart';
import '../../core/device/device_identity.dart';
import '../../features/approvals/approvals_module.dart';
import '../../features/attendance/attendance_module.dart';
import '../../features/auth/auth_module.dart';
import '../../features/company_overview/company_overview_module.dart';
import '../../features/custody/custody_module.dart';
import '../../features/dashboard/dashboard_module.dart';
import '../../features/delegations/delegations_module.dart';
import '../../features/employees/employees_module.dart';
import '../../features/expenses/expenses_module.dart';
import '../../features/files/files_module.dart';
import '../../features/hr_followup/hr_followup_module.dart';
import '../../features/hr_letters/hr_letters_module.dart';
import '../../features/messages/messages_module.dart';
import '../../features/notifications/notifications_module.dart';
import '../../features/org_chart/org_chart_module.dart';
import '../../features/payroll_runs/payroll_runs_module.dart';
import '../../features/payslips/payslips_module.dart';
import '../../features/profile/profile_module.dart';
import '../../features/purchases/purchases_module.dart';
import '../../features/requests/requests_module.dart';
import '../../features/talent/talent_module.dart';
import '../../features/team_attendance/team_attendance_module.dart';
import '../../features/transfers/transfers_module.dart';
import '../../features/users/users_module.dart';

/// يسجّل كل التبعيات. كل ميزة تسجّل ما يخصها في وحدتها، فميزة جديدة = سطر هنا.
Future<void> configureDependencies() async {
  _registerCore(await SharedPreferences.getInstance());

  registerAuthModule(getIt);
  registerProfileModule(getIt);
  registerAttendanceModule(getIt);
  registerRequestsModule(getIt);
  registerPayslipsModule(getIt);
  registerApprovalsModule(getIt);
  registerNotificationsModule(getIt);
  registerCompanyOverviewModule(getIt);
  registerDashboardModule(getIt);
  registerPayrollRunsModule(getIt);
  registerMessagesModule(getIt);
  registerUsersModule(getIt);
  registerPurchasesModule(getIt);
  registerTransfersModule(getIt);
  registerExpensesModule(getIt);
  registerFilesModule(getIt);
  registerEmployeesModule(getIt);
  registerHrFollowupModule(getIt);
  registerDelegationsModule(getIt);
  registerCustodyModule(getIt);
  registerHrLettersModule(getIt);
  registerTalentModule(getIt);
  registerTeamAttendanceModule(getIt);
  registerOrgChartModule(getIt);
}

void _registerCore(SharedPreferences preferences) {
  const secureStorage = FlutterSecureStorage();

  final baseOptions = BaseOptions(
    baseUrl: AppConfig.apiBase,
    connectTimeout: AppConfig.connectTimeout,
    receiveTimeout: AppConfig.receiveTimeout,
    contentType: Headers.jsonContentType,
  );

  getIt
    ..registerSingleton<SessionManager>(
      SessionManager(
        const SecureTokenStorage(secureStorage),
        snapshots: const SecureAccessSnapshotStorage(secureStorage),
      ),
    )
    ..registerLazySingleton<TokenRefresher>(
      () => TokenRefresher(getIt(), Dio(baseOptions)),
    )
    ..registerLazySingleton<Dio>(() {
      final dio = Dio(baseOptions);
      return dio..interceptors.add(AuthInterceptor(getIt(), getIt(), dio));
    })
    ..registerLazySingleton<ApiClient>(() => ApiClient(getIt()))
    // الصلاحيات من السيرفر (GET /auth/me): تُجلب كلما طلبتها الجلسة
    ..registerLazySingleton<AccessSync>(
      () => AccessSync(getIt(), getIt())..start(),
    )
    ..registerLazySingleton<DeviceAuth>(LocalDeviceAuth.new)
    ..registerLazySingleton<DeviceIdentity>(
      () => DeviceIdentity(secureStorage, DeviceInfoPlugin()),
    )
    ..registerLazySingleton(() => AppLockCubit(preferences, getIt()))
    ..registerFactory(() => ThemeCubit(preferences))
    ..registerFactory(() => ConnectivityCubit(Connectivity()));
}
