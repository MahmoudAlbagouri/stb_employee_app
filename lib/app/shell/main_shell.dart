import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/stb_feedback.dart';

import '../../core/access/capabilities.dart';
import '../../features/approvals/presentation/cubit/approvals_cubit.dart';

/// تبويبات الشريط السفلي. الترتيب يطابق فروع `StatefulShellRoute`.
enum AppTab {
  home('الرئيسية', LucideIcons.house),
  attendance('الحضور', LucideIcons.fingerprint),
  requests('طلباتي', LucideIcons.clipboardList),
  manage('الإدارة', LucideIcons.briefcaseBusiness),
  profile('ملفي', LucideIcons.user);

  const AppTab(this.label, this.icon);

  final String label;
  final IconData icon;

  bool isVisibleTo(Capabilities capabilities) => switch (this) {
    AppTab.attendance => capabilities.seesAttendance,
    AppTab.requests => capabilities.seesRequests,
    AppTab.manage => capabilities.seesManagement,
    AppTab.home || AppTab.profile => true,
  };
}

/// هيكل التطبيق بعد الدخول. التبويبات المتاحة تُبنى من الصلاحيات.
///
/// لا يتعامل مع شريط الحالة: كل صفحة تأخذ مسافته مرة واحدة من `AppBar` أو من
/// رأسها، ولا شيء هنا يضيفها فوقها. شريط انقطاع الاتصال فوق التبويبات لهذا السبب.
class MainShell extends StatelessWidget {
  const MainShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final capabilities = context.watch<Capabilities>();
    final tabs = AppTab.values
        .where((tab) => tab.isVisibleTo(capabilities))
        .toList();

    final current = AppTab.values[navigationShell.currentIndex];
    final selected = tabs.indexOf(current);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const OfflineBanner(),
          const _GlowLine(),
          NavigationBar(
            selectedIndex: selected < 0 ? 0 : selected,
            onDestinationSelected: (index) {
              final branch = tabs[index].index;
              navigationShell.goBranch(
                branch,
                initialLocation: branch == navigationShell.currentIndex,
              );
            },
            destinations: [
              for (final tab in tabs)
                NavigationDestination(
                  icon: _TabIcon(tab: tab),
                  selectedIcon: _PopIn(child: _TabIcon(tab: tab)),
                  label: tab.label,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// خط فاصل 1px أعلى الشريط (كان خطاً مضيئاً بتدرج).
class _GlowLine extends StatelessWidget {
  const _GlowLine();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(height: 1, color: colors.border);
  }
}

/// أيقونة التبويب المختار تقفز حين يُختار.
class _PopIn extends StatelessWidget {
  const _PopIn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0.6, end: 1),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : StbMotion.slow,
    curve: StbMotion.overshoot,
    builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
    child: child,
  );
}

class _TabIcon extends StatelessWidget {
  const _TabIcon({required this.tab});

  final AppTab tab;

  @override
  Widget build(BuildContext context) =>
      tab == AppTab.manage ? _ApprovalsIcon(icon: tab.icon) : Icon(tab.icon);
}

class _ApprovalsIcon extends StatelessWidget {
  const _ApprovalsIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final count = context.select((ApprovalsCubit cubit) => cubit.pendingCount);
    return Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      child: Icon(icon),
    );
  }
}
