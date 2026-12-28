import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:stb_core/widgets/stb_background.dart';

import '../../core/routing/app_routes.dart';
import '../../features/attendance/presentation/pages/attendance_page.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/pages/change_password_page.dart';
import '../../features/auth/presentation/pages/disclaimer_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/auth/presentation/pages/update_required_page.dart';
import '../../features/custody/presentation/pages/my_custody_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/delegations/presentation/pages/delegations_page.dart';
import '../../features/employees/domain/employee_ref.dart';
import '../../features/employees/presentation/employee_file_page.dart';
import '../../features/employees/presentation/employees_page.dart';
import '../../features/expenses/presentation/pages/new_expense_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/hr_followup/presentation/hr_followup_page.dart';
import '../../features/hr_letters/presentation/pages/letter_page.dart';
import '../../features/hr_letters/presentation/pages/my_letters_page.dart';
import '../../features/management/presentation/management_page.dart';
import '../../features/messages/presentation/pages/message_page.dart';
import '../../features/messages/presentation/pages/sent_messages_page.dart';
import '../../features/notifications/presentation/pages/notification_settings_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/org_chart/presentation/pages/org_chart_page.dart';
import '../../features/payroll_runs/presentation/pages/payroll_run_page.dart';
import '../../features/payroll_runs/presentation/pages/payroll_runs_page.dart';
import '../../features/payslips/presentation/pages/payslip_detail_page.dart';
import '../../features/payslips/presentation/pages/payslips_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/purchases/presentation/pages/purchases_pages.dart';
import '../../features/requests/domain/request_item.dart';
import '../../features/requests/presentation/pages/company_requests_page.dart';
import '../../features/requests/presentation/pages/new_advance_page.dart';
import '../../features/requests/presentation/pages/new_attendance_request_page.dart';
import '../../features/requests/presentation/pages/new_leave_page.dart';
import '../../features/requests/presentation/pages/new_loan_page.dart';
import '../../features/requests/presentation/pages/new_resignation_page.dart';
import '../../features/requests/presentation/pages/request_detail_page.dart';
import '../../features/requests/presentation/pages/requests_page.dart';
import '../../features/talent/presentation/pages/my_training_page.dart';
import '../../features/talent/presentation/pages/review_page.dart';
import '../../features/talent/presentation/pages/reviews_page.dart';
import '../../features/team_attendance/presentation/pages/team_attendance_page.dart';
import '../../features/transfers/presentation/pages/transfers_pages.dart';
import '../../features/users/presentation/pages/users_page.dart';
import '../session_scope.dart';
import '../shell/fading_branches.dart';
import '../shell/main_shell.dart';

const _publicRoutes = {
  AppRoutes.login,
  AppRoutes.forgotPassword,
  AppRoutes.resetPassword,
};

const _entryRoutes = {
  AppRoutes.splash,
  AppRoutes.updateRequired,
  AppRoutes.disclaimer,
  ..._publicRoutes,
};

/// أين يجب أن يكون المستخدم حسب حالة الدخول؛ `null` = يبقى حيث هو.
String? redirectFor(AuthState state, String location) => switch (state) {
  AuthInitial() => location == AppRoutes.splash ? null : AppRoutes.splash,
  AuthUpdateRequired() => AppRoutes.updateRequired,
  Unauthenticated() =>
    _publicRoutes.contains(location) ? null : AppRoutes.login,
  DisclaimerRequired() => AppRoutes.disclaimer,
  Authenticated() => _entryRoutes.contains(location) ? AppRoutes.home : null,
};

GoRouter buildRouter(AuthBloc authBloc) => GoRouter(
  initialLocation: AppRoutes.splash,
  refreshListenable: _StreamListenable(authBloc.stream),
  redirect: (_, state) => redirectFor(authBloc.state, state.matchedLocation),
  routes: [
    _page(AppRoutes.splash, (_) => const SplashPage()),
    _page(AppRoutes.updateRequired, (_) => const UpdateRequiredPage()),
    _page(AppRoutes.login, (_) => const LoginPage()),
    _page(AppRoutes.forgotPassword, (_) => const ForgotPasswordPage()),
    _page(
      AppRoutes.resetPassword,
      (state) => ResetPasswordPage(email: state.extra as String? ?? ''),
    ),
    _page(AppRoutes.disclaimer, (_) => const DisclaimerPage()),
    StatefulShellRoute(
      // خلفية واحدة للتبويبات: تتبدل فوقها ولا تتبدل هي
      builder: (_, _, navigationShell) => SessionPage(
        child: StbBackground(
          child: MainShell(navigationShell: navigationShell),
        ),
      ),
      navigatorContainerBuilder: (_, navigationShell, children) =>
          FadingBranches(
            currentIndex: navigationShell.currentIndex,
            children: children,
          ),
      branches: [
        _tab(AppRoutes.home, const HomePage()),
        _tab(AppRoutes.attendance, const AttendancePage()),
        _tab(AppRoutes.requests, const RequestsPage()),
        _tab(AppRoutes.manage, const ManagementPage()),
        _tab(AppRoutes.profile, const ProfilePage()),
      ],
    ),
    _sessionPage(AppRoutes.notifications, (_) => const NotificationsPage()),
    _sessionPage(
      AppRoutes.payslips,
      (_) => const PayslipsPage(),
      routes: [
        _sessionPage(
          ':id',
          (state) => PayslipDetailPage(id: state.pathParameters['id']!),
        ),
      ],
    ),
    // extra: الموظف الذي يُسجَّل الطلب عنه من الإدارة (فارغ = صاحب الحساب)
    _sessionPage(
      AppRoutes.newLeave,
      (state) => NewLeavePage(employee: state.extra as EmployeeRef?),
    ),
    _sessionPage(
      AppRoutes.newAdvance,
      (state) => NewAdvancePage(employee: state.extra as EmployeeRef?),
    ),
    _sessionPage(
      AppRoutes.newLoan,
      (state) => NewLoanPage(employee: state.extra as EmployeeRef?),
    ),
    _sessionPage(AppRoutes.newResignation, (_) => const NewResignationPage()),
    _sessionPage(
      AppRoutes.newAttendance,
      (_) => const NewAttendanceRequestPage(),
    ),
    _sessionPage(
      AppRoutes.request(':kind', ':id'),
      (state) => RequestDetailPage(
        kind:
            RequestKind.parse(state.pathParameters['kind']) ??
            RequestKind.leave,
        id: state.pathParameters['id']!,
      ),
    ),
    _sessionPage(AppRoutes.companyRequests, (_) => const CompanyRequestsPage()),
    _sessionPage(
      AppRoutes.delegations,
      (_) => const DelegationsPage(company: false),
    ),
    _sessionPage(AppRoutes.custody, (_) => const MyCustodyPage()),
    _sessionPage(
      AppRoutes.letters,
      (_) => const MyLettersPage(),
      routes: [
        _sessionPage(
          ':id',
          (state) => LetterPage(id: state.pathParameters['id']!),
        ),
      ],
    ),
    _sessionPage(
      AppRoutes.myReviews,
      (_) => const ReviewsPage(team: false),
      routes: [
        _sessionPage(
          ':id',
          (state) => ReviewPage(id: state.pathParameters['id']!),
        ),
      ],
    ),
    _sessionPage(AppRoutes.teamReviews, (_) => const ReviewsPage(team: true)),
    _sessionPage(AppRoutes.training, (_) => const MyTrainingPage()),
    _sessionPage(
      AppRoutes.companyDelegations,
      (_) => const DelegationsPage(company: true),
    ),
    _sessionPage(
      AppRoutes.notificationSettings,
      (_) => const NotificationSettingsPage(),
    ),
    _sessionPage(AppRoutes.changePassword, (_) => const ChangePasswordPage()),
    _sessionPage(AppRoutes.sentMessages, (_) => const SentMessagesPage()),
    _sessionPage(AppRoutes.teamAttendance, (_) => const TeamAttendancePage()),
    _sessionPage(
      AppRoutes.orgChart,
      (state) => OrgChartPage(focusId: state.uri.queryParameters['open']),
    ),
    _sessionPage(AppRoutes.dashboard, (_) => const DashboardPage()),
    _sessionPage(AppRoutes.hrFollowup, (_) => const HrFollowupPage()),
    _sessionPage(
      AppRoutes.employees,
      (_) => const EmployeesPage(),
      routes: [
        _sessionPage(
          ':id',
          (state) => EmployeeFilePage(id: state.pathParameters['id']!),
        ),
      ],
    ),
    _sessionPage(
      AppRoutes.payrollRuns,
      (_) => const PayrollRunsPage(),
      routes: [
        _sessionPage(
          ':id',
          (state) => PayrollRunPage(id: state.pathParameters['id']!),
        ),
      ],
    ),
    _sessionPage(AppRoutes.message, (_) => const MessagePage()),
    _sessionPage(AppRoutes.users, (_) => const UsersPage()),
    _sessionPage(
      AppRoutes.purchases,
      (_) => const PurchasesPage(),
      routes: [
        _sessionPage(
          ':id',
          (state) => PurchaseDraftPage(id: state.pathParameters['id']!),
        ),
      ],
    ),
    _sessionPage(
      AppRoutes.transfers,
      (_) => const TransfersPage(),
      routes: [
        _sessionPage(
          ':id',
          (state) => TransferPage(id: state.pathParameters['id']!),
        ),
      ],
    ),
    _sessionPage(AppRoutes.newExpense, (_) => const NewExpensePage()),
  ],
);

/// صفحة فوق خلفية الهوية. الصفحات نفسها شفافة، فكل مسار يُعرَّف بهذه أو بـ
/// [_sessionPage].
GoRoute _page(
  String path,
  Widget Function(GoRouterState state) page, {
  List<RouteBase> routes = const [],
}) => GoRoute(
  path: path,
  routes: routes,
  builder: (_, state) => StbBackground(child: page(state)),
);

/// صفحة من صفحات ما بعد الدخول: تحتاج الجلسة، فتبقيها حيّة ما دامت معروضة.
GoRoute _sessionPage(
  String path,
  Widget Function(GoRouterState state) page, {
  List<RouteBase> routes = const [],
}) => _page(path, (state) => SessionPage(child: page(state)), routes: routes);

StatefulShellBranch _tab(String path, Widget page) => StatefulShellBranch(
  routes: [GoRoute(path: path, builder: (_, _) => page)],
);

/// يعيد تقييم التوجيه مع كل تغيّر في حالة الدخول.
class _StreamListenable extends ChangeNotifier {
  _StreamListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
