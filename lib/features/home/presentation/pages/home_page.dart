import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../approvals/presentation/cubit/approvals_cubit.dart';
import '../../../attendance/presentation/cubit/attendance_cubits.dart';
import '../../../company_overview/presentation/company_overview_card.dart';
import '../../../dashboard/presentation/cubit/dashboard_cubit.dart';
import '../../../dashboard/presentation/widgets/dashboard_view.dart';
import '../../../notifications/presentation/bloc/notifications_bloc.dart';
import '../../../profile/domain/employee_profile.dart';
import '../../../profile/presentation/cubit/profile_cubit.dart';
import '../../../profile/presentation/widgets/profile_cards.dart';
import '../widgets/home_header.dart';
import '../widgets/pending_approvals_banner.dart';
import '../widgets/quick_actions.dart';
import '../widgets/today_summary_card.dart';

/// الرئيسية تتشكل بالصلاحيات: الموظف يرى يومه وخدماته، والمدير يرى ما ينتظره،
/// والمالك بلا ملف موظف يرى أرقام شركته.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  /// مقدار دخول الكارت الأول في الرأس الكحلي
  static const _headerOverlap = 28.0;

  Future<void> _refresh(BuildContext context, Capabilities capabilities) {
    final notifications = Completer<void>();
    if (capabilities.seesNotifications) {
      context.read<NotificationsBloc>().add(
        NotificationsRefreshed(done: notifications),
      );
    } else {
      notifications.complete();
    }
    return Future.wait([
      context.read<ProfileCubit>().refresh(),
      notifications.future,
      if (capabilities.seesAttendance)
        context.read<TodayAttendanceCubit>().refresh(),
      if (capabilities.seesApprovals) context.read<ApprovalsCubit>().refresh(),
      if (_ownsDashboard(capabilities))
        context.read<DashboardCubit>().refresh()
      else if (capabilities.seesDashboard)
        context.read<CompanyOverviewCubit>().refresh(),
    ]);
  }

  /// مالك بلا ملف موظف: لا يوم له يُعرض، فرئيسيته لوحة الشركة كاملة
  static bool _ownsDashboard(Capabilities capabilities) =>
      !capabilities.isEmployee && capabilities.seesDashboard;

  @override
  Widget build(BuildContext context) => BlocProvider(
    // كسول: لا يُنشأ ولا يطلب شيئاً إلا لمن تُعرض له اللوحة
    create: (_) => getIt<DashboardCubit>()..load(),
    child: Builder(builder: _buildHome),
  );

  Widget _buildHome(BuildContext context) {
    final capabilities = context.watch<Capabilities>();

    final floatsOverHeader = capabilities.seesAttendance;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, capabilities),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            HomeHeader(
              showBell: capabilities.seesNotifications,
              bottomInset: floatsOverHeader ? _headerOverlap * 2 : StbSpace.s5,
            ),
            Transform.translate(
              offset: Offset(0, floatsOverHeader ? -_headerOverlap : 0),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  StbSpace.s4,
                  floatsOverHeader ? 0 : StbSpace.s4,
                  StbSpace.s4,
                  StbSpace.s4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  // كل قسم يأخذ مسافته حين يظهر: القسم الفارغ لا يترك فراغاً
                  children: staggered([
                    if (capabilities.seesAttendance)
                      Padding(
                        padding: const EdgeInsets.only(bottom: StbSpace.s5),
                        // يطفو فوق الرأس الكحلي: سطح مصمت تحت زجاجه
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: context.colors.surface2,
                            borderRadius: StbRadius.card,
                          ),
                          child: const TodaySummaryCard(),
                        ),
                      ),
                    if (capabilities.seesApprovals)
                      const PendingApprovalsBanner(),
                    QuickActions(capabilities: capabilities),
                    if (_ownsDashboard(capabilities))
                      const DashboardView()
                    else if (capabilities.seesDashboard)
                      const CompanyOverviewCard(),
                    const _LeaveBalanceSection(),
                  ]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LeaveBalanceSection extends StatelessWidget {
  const _LeaveBalanceSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ResourceState<EmployeeProfile>>(
      builder: (context, state) {
        final balance = state.dataOrNull?.leaveBalance;
        return balance == null
            ? const SizedBox.shrink()
            : LeaveBalanceCard(balance: balance);
      },
    );
  }
}
