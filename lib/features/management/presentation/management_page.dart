import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../core/access/capabilities.dart';
import '../../../core/routing/app_routes.dart';
import '../../approvals/presentation/cubit/approvals_cubit.dart';
import '../../approvals/presentation/widgets/approval_card.dart';
import '../../employees/presentation/employee_picker.dart';
import '../../requests/domain/request_item.dart';
import '../../requests/presentation/widgets/new_request.dart';
import 'management_cubit.dart';

/// تبويب الإدارة: إجراءات المالك والمدير في أعلاه، وما ينتظر قراره تحتها.
/// كل بطاقة تظهر بصلاحيتها، والسيرفر يعيد التحقق عند التنفيذ.
class ManagementPage extends StatelessWidget {
  const ManagementPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => ManagementCubit(
      getIt(),
      getIt(),
      getIt(),
      () => context.read<Capabilities>(),
    )..load(),
    child: const _ManagementView(),
  );
}

class _ManagementView extends StatelessWidget {
  const _ManagementView();

  Future<void> _refresh(BuildContext context) => Future.wait([
    context.read<ApprovalsCubit>().refresh(),
    context.read<ManagementCubit>().refresh(),
  ]);

  @override
  Widget build(BuildContext context) {
    final capabilities = context.watch<Capabilities>();
    final counts =
        context.watch<ManagementCubit>().state.dataOrNull ??
        const ManagementCounts();

    Future<void> open(String route) async {
      final cubit = context.read<ManagementCubit>();
      await context.push(route);
      await cubit.refresh();
    }

    // يختار الموظف ثم نوع الطلب: الطلب يمر بمسار اعتماده كأي طلب
    Future<void> register() async {
      final employee = await pickEmployee(context);
      if (employee == null || !context.mounted) return;
      final approvals = context.read<ApprovalsCubit>();
      final sent = await showNewRequestSheet(
        context,
        registerableRequestKinds(capabilities),
        employee: employee,
      );
      if (sent) await approvals.refresh();
    }

    // مجموعات بدل شبكة واحدة طويلة: مجموعة بلا إجراء لا يظهر عنوانها
    final groups = <(String, List<Widget>)>[
      (
        'الموظفون',
        [
          if (capabilities.seesHrFollowup)
            _Action(
              icon: LucideIcons.listChecks,
              label: 'محتاج متابعة',
              count: counts.followups,
              onTap: () => open(AppRoutes.hrFollowup),
            ),
          if (capabilities.seesEmployees)
            _Action(
              icon: LucideIcons.users,
              label: 'الموظفون',
              onTap: () => open(AppRoutes.employees),
            ),
          if (capabilities.seesTeamAttendance)
            _Action(
              icon: LucideIcons.fingerprint,
              label: 'حضور الموظفين',
              onTap: () => open(AppRoutes.teamAttendance),
            ),
          if (capabilities.seesOrgChart)
            _Action(
              icon: LucideIcons.network,
              label: 'الهيكل التنظيمي',
              onTap: () => open(AppRoutes.orgChart),
            ),
          if (capabilities.reviewsTeam)
            _Action(
              icon: LucideIcons.star,
              label: 'تقييم فريقي',
              onTap: () => open(AppRoutes.teamReviews),
            ),
          if (capabilities.sendsMessages)
            _Action(
              icon: LucideIcons.megaphone,
              label: 'رسالة للموظفين',
              onTap: () => open(AppRoutes.message),
            ),
        ],
      ),
      (
        'الطلبات والرواتب',
        [
          if (capabilities.seesCompanyRequests)
            _Action(
              icon: LucideIcons.clipboardList,
              label: 'كل الطلبات',
              onTap: () => open(AppRoutes.companyRequests),
            ),
          if (capabilities.registersRequests)
            _Action(
              icon: LucideIcons.clipboardPlus,
              label: 'طلب عن موظف',
              onTap: register,
            ),
          if (capabilities.managesDelegations)
            _Action(
              icon: LucideIcons.userCog,
              label: 'التفويضات',
              onTap: () => open(AppRoutes.companyDelegations),
            ),
          if (capabilities.seesPayrollRuns)
            _Action(
              icon: LucideIcons.wallet,
              label: 'مسيرات الرواتب',
              onTap: () => open(AppRoutes.payrollRuns),
            ),
        ],
      ),
      (
        'الشركة',
        [
          if (capabilities.seesDashboard)
            _Action(
              icon: LucideIcons.chartPie,
              label: 'لوحة الشركة',
              onTap: () => open(AppRoutes.dashboard),
            ),
          if (capabilities.approvesPurchases)
            _Action(
              icon: LucideIcons.shoppingCart,
              label: 'اعتماد المشتريات',
              count: counts.purchaseDrafts,
              onTap: () => open(AppRoutes.purchases),
            ),
          if (capabilities.receivesTransfers)
            _Action(
              icon: LucideIcons.truck,
              label: 'استلام التحويلات',
              count: counts.transfersInTransit,
              onTap: () => open(AppRoutes.transfers),
            ),
          if (capabilities.recordsExpenses)
            _Action(
              icon: LucideIcons.receipt,
              label: 'سند صرف',
              onTap: () => open(AppRoutes.newExpense),
            ),
          if (capabilities.managesUsers)
            _Action(
              icon: LucideIcons.userCog,
              label: 'المستخدمون',
              onTap: () => open(AppRoutes.users),
            ),
        ],
      ),
    ];

    // ما ينتظر قراره أولاً، وحين لا شيء تتقدم الإجراءات
    final hasPending =
        context.watch<ApprovalsCubit>().state.dataOrNull?.isNotEmpty ?? false;

    return Scaffold(
      appBar: const StbPageBar(title: 'الإدارة', subtitle: 'قراراتك وإجراءاتك'),
      body: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            StbSpace.s4,
            StbSpace.s2,
            StbSpace.s4,
            StbSpace.s8,
          ),
          children: [
            if (capabilities.seesApprovals && hasPending) const _Pending(),
            for (final (title, actions) in groups)
              if (actions.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: StbSpace.s3),
                  child: SectionTitle(title),
                ),
                FadeSlideIn(child: StbGrid(columns: 3, children: actions)),
              ],
            if (capabilities.seesApprovals && !hasPending) const _Pending(),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.count = 0,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return StbCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: StbSpace.s1,
        vertical: StbSpace.s3,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            child: StbIconTile(icon: icon, color: colors.accent),
          ),
          const SizedBox(height: StbSpace.s2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}

/// ما ينتظر القرار: الطلبات والمكافآت، الأقدم أولاً.
class _Pending extends StatelessWidget {
  const _Pending();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ApprovalsCubit, ResourceState<List<RequestItem>>>(
      builder: (context, state) {
        final items = state.dataOrNull;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(
                top: StbSpace.s6,
                bottom: StbSpace.s1,
              ),
              child: SectionTitle(
                items == null || items.isEmpty
                    ? 'بانتظار قرارك'
                    : 'بانتظار قرارك (${items.length})',
              ),
            ),
            switch (state) {
              ResourceLoading() => const SizedBox(
                height: 240,
                child: LoadingSkeleton(itemCount: 2, itemHeight: 140),
              ),
              ResourceFailed(:final failure) => SizedBox(
                height: 320,
                child: ErrorView(
                  failure: failure,
                  onRetry: context.read<ApprovalsCubit>().load,
                ),
              ),
              ResourceLoaded(:final data) when data.isEmpty => const SizedBox(
                height: 300,
                child: EmptyView(
                  title: 'لا شيء ينتظر قرارك',
                  subtitle: 'كل الطلبات تم البت فيها',
                  icon: LucideIcons.circleCheck,
                ),
              ),
              ResourceLoaded(:final data) => Column(
                children: [
                  for (final (index, item) in data.indexed)
                    Padding(
                      key: ValueKey(item.id),
                      padding: const EdgeInsets.only(bottom: StbSpace.s3),
                      child: entrance(index, ApprovalCard(item: item)),
                    ),
                ],
              ),
            },
          ],
        );
      },
    );
  }
}
