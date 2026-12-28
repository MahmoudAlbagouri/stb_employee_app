import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../requests/presentation/widgets/new_request.dart';
import '../../../requests/presentation/widgets/request_ui.dart';

/// اختصارات الموظف، حسب ما تتيحه صلاحياته وباقة شركته.
class QuickActions extends StatelessWidget {
  const QuickActions({required this.capabilities, super.key});

  final Capabilities capabilities;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final actions = <Widget>[
      for (final kind in availableRequestKinds(capabilities))
        _Action(
          icon: kind.icon,
          color: kind.color(context),
          label: 'طلب ${kind.label}',
          onTap: () => openRequestForm(context, kind),
        ),
      if (capabilities.seesPayslips)
        _Action(
          icon: LucideIcons.receiptText,
          color: colors.info,
          label: 'قسائم الراتب',
          onTap: () => context.push(AppRoutes.payslips),
        ),
    ];
    if (actions.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: StbSpace.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('خدمات سريعة'),
          StbGrid(columns: 3, children: actions),
        ],
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return StbCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: StbSpace.s1,
        vertical: StbSpace.s3,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          StbIconTile(icon: icon, color: color),
          const SizedBox(height: StbSpace.s2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
    );
  }
}
