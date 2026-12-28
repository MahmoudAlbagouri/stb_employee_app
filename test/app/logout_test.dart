import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/network/connectivity_cubit.dart';
import 'package:stb_core/session/auth_tokens.dart';
import 'package:stb_core/session/session_manager.dart';
import 'package:stb_core/theme/theme_cubit.dart';
import 'package:stp_employee/app/shell/main_shell.dart';
import 'package:stp_employee/app/stb_app.dart';
import 'package:stp_employee/core/access/capabilities.dart';
import 'package:stp_employee/core/device/app_lock.dart';
import 'package:stp_employee/core/device/device_auth.dart';
import 'package:stp_employee/core/device/location_service.dart';
import 'package:stp_employee/features/approvals/domain/approvals_repository.dart';
import 'package:stp_employee/features/attendance/domain/attendance_repository.dart';
import 'package:stp_employee/features/attendance/presentation/bloc/punch_bloc.dart';
import 'package:stp_employee/features/attendance/presentation/cubit/attendance_cubits.dart';
import 'package:stp_employee/features/auth/domain/auth_repository.dart';
import 'package:stp_employee/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:stp_employee/features/auth/presentation/pages/login_page.dart';
import 'package:stp_employee/features/company_overview/domain/company_overview.dart';
import 'package:stp_employee/features/company_overview/presentation/company_overview_card.dart';
import 'package:stp_employee/features/files/domain/files_repository.dart';
import 'package:stp_employee/features/hr_followup/domain/hr_followup.dart';
import 'package:stp_employee/features/notifications/domain/notifications_repository.dart';
import 'package:stp_employee/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:stp_employee/features/profile/domain/profile_repository.dart';
import 'package:stp_employee/features/profile/presentation/cubit/profile_cubit.dart';
import 'package:stp_employee/features/purchases/domain/purchase_draft.dart';
import 'package:stp_employee/features/requests/domain/requests_repository.dart';
import 'package:stp_employee/features/transfers/domain/stock_transfer.dart';
import 'package:timezone/data/latest_10y.dart' as timezones;

import '../support/fixtures.dart';

/// كل طلب ينتظر بلا نهاية: الشاشات تبقى في التحميل، والاختبار عن التوجيه فقط.
mixin _Pending {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #events
      ? const Stream<Never>.empty()
      : Completer<Never>().future;
}

class _Profile with _Pending implements ProfileRepository {}

class _Attendance with _Pending implements AttendanceRepository {}

class _Location with _Pending implements LocationService {}

class _Requests with _Pending implements RequestsRepository {}

class _Approvals with _Pending implements ApprovalsRepository {}

class _Purchases with _Pending implements PurchasesRepository {}

class _Transfers with _Pending implements TransfersRepository {}

class _Followups with _Pending implements HrFollowupRepository {}

class _Overview with _Pending implements CompanyOverviewRepository {}

class _Notifications with _Pending implements NotificationsRepository {}

class _Files with _Pending implements FilesRepository {}

class _Connectivity with _Pending implements Connectivity {
  @override
  Stream<List<ConnectivityResult>> get onConnectivityChanged =>
      const Stream.empty();

  @override
  Future<List<ConnectivityResult>> checkConnectivity() async => const [
    ConnectivityResult.wifi,
  ];
}

class _Device with _Pending implements DeviceAuth {}

class _Auth with _Pending implements AuthRepository {
  _Auth(this._sessions);

  final SessionManager _sessions;

  @override
  Future<bool> isUpdateRequired() async => false;

  @override
  Future<Set<String>?> planFeatures() async => null;

  @override
  Future<void> logout() => _sessions.clear();
}

void main() {
  setUpAll(() async {
    timezones.initializeTimeZones();
    await initializeDateFormatting('ar');
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    // مالك يرى كل التبويبات: الرئيسية، الحضور، الطلبات، الاعتمادات، ملفه
    final sessions = SessionManager(
      MemoryTokenStorage(
        AuthTokens(
          accessToken: tokenWith({
            'sub': 'u1',
            'tenantId': 't1',
            'employeeId': 'e1',
            'isSuperAdmin': true,
            'isDisclaimerAccepted': true,
          }),
          refreshToken: 'refresh',
        ),
      ),
    );

    getIt
      ..registerSingleton(sessions)
      ..registerSingleton<AuthRepository>(_Auth(sessions))
      ..registerSingleton<ProfileRepository>(_Profile())
      ..registerSingleton<AttendanceRepository>(_Attendance())
      ..registerSingleton<RequestsRepository>(_Requests())
      ..registerSingleton<ApprovalsRepository>(_Approvals())
      ..registerSingleton<PurchasesRepository>(_Purchases())
      ..registerSingleton<TransfersRepository>(_Transfers())
      ..registerSingleton<HrFollowupRepository>(_Followups())
      ..registerSingleton<CompanyOverviewRepository>(_Overview())
      ..registerSingleton<NotificationsRepository>(_Notifications())
      ..registerSingleton<FilesRepository>(_Files())
      ..registerFactory(() => AuthBloc(getIt(), getIt()))
      ..registerFactory(() => ProfileCubit(getIt()))
      ..registerSingleton<LocationService>(_Location())
      ..registerFactory(() => TodayAttendanceCubit(getIt()))
      ..registerFactory(() => AttendanceMonthCubit(getIt()))
      ..registerFactory(() => PunchBloc(getIt(), getIt(), getIt()))
      ..registerFactory(() => CompanyOverviewCubit(getIt()))
      ..registerFactory(() => NotificationsBloc(getIt()))
      ..registerSingleton(AppLockCubit(preferences, _Device()))
      ..registerFactory(() => ThemeCubit(preferences))
      ..registerFactory(() => ConnectivityCubit(_Connectivity()));
  });

  tearDown(getIt.reset);

  testWidgets('logging out from inside the app shows no error on the way', (
    tester,
  ) async {
    await tester.pumpWidget(const StbApp());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(MainShell), findsOneWidget);

    for (final tab in AppTab.values.reversed) {
      await tester.tap(find.text(tab.label).last);
      await tester.pump(const Duration(milliseconds: 300));
    }

    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);

    tester
        .element(find.byType(MainShell))
        .read<AuthBloc>()
        .add(const AuthLogoutRequested());
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    FlutterError.onError = previous;

    // صفحات الجلسة تبقى طوال انتقال شاشة الدخول، ولا تفقد بياناتها وهي تخرج
    expect(errors.map((e) => e.exceptionAsString()), isEmpty);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(MainShell, skipOffstage: false), findsNothing);

    // وبعد إغلاقها تُهدم الجلسة: لا يبقى منها شيء في الذاكرة
    expect(
      () => tester.element(find.byType(LoginPage)).read<Capabilities>(),
      throwsA(isA<ProviderNotFoundException>()),
    );
  });
}
