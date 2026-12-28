import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../core/access/capabilities.dart';
import '../../../core/routing/app_routes.dart';
import '../domain/hr_followup.dart';

class HrFollowupCubit extends ResourceCubit<HrFollowup> {
  HrFollowupCubit(HrFollowupRepository repository) : super(repository.followup);
}

/// «محتاج متابعة»: ما يحتاج تحركاً الآن بأسماء أصحابه، وكل اسم يفتح ملفه.
class HrFollowupPage extends StatelessWidget {
  const HrFollowupPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => HrFollowupCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'محتاج متابعة',
        subtitle: 'ما ينتهي قريباً، وما ينقص، وما لم يُصرف',
      ),
      body: ResourceView<HrFollowupCubit, HrFollowup>(
        isEmpty: (data) => data.isEmpty,
        empty: const EmptyView(
          title: 'لا شيء يحتاج متابعة',
          subtitle: 'العقود والملفات والمستحقات كلها في وقتها',
          icon: LucideIcons.circleCheck,
        ),
        builder: (context, data) => ListView(
          padding: const EdgeInsets.fromLTRB(
            StbSpace.s4,
            StbSpace.s2,
            StbSpace.s4,
            StbSpace.s8,
          ),
          children: [
            if (data.payroll case final payroll?) _PayrollNotice(payroll),
            for (final section in FollowupSection.values)
              if (data.of(section) case final groups
                  when groups.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: StbSpace.s5),
                  child: SectionTitle(section.title),
                ),
                for (final group in groups)
                  Padding(
                    key: ValueKey(group.kind),
                    padding: const EdgeInsets.only(bottom: StbSpace.s3),
                    child: _GroupCard(group: group),
                  ),
              ],
          ],
        ),
      ),
    ),
  );
}

class _PayrollNotice extends StatelessWidget {
  const _PayrollNotice(this.payroll);

  final FollowupPayroll payroll;

  @override
  Widget build(BuildContext context) {
    final month = context.fmt.month(payroll.month, payroll.year);
    return StbCard(
      onTap: () => context.push(AppRoutes.payrollRuns),
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Row(
        children: [
          StbIconTile(icon: LucideIcons.wallet, color: context.colors.warning),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Text(
              payroll.isDraft
                  ? 'مسير $month جاهز ولم يُصرف'
                  : 'مسير $month لم يُعدّ بعد',
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
          const Icon(LucideIcons.chevronLeft, size: 18),
        ],
      ),
    );
  }
}

class _GroupCard extends StatefulWidget {
  const _GroupCard({required this.group});

  final FollowupGroup group;

  @override
  State<_GroupCard> createState() => _GroupCardState();
}

class _GroupCardState extends State<_GroupCard> {
  static const _preview = 4;

  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final group = widget.group;
    final textTheme = Theme.of(context).textTheme;
    final opensFiles = context.watch<Capabilities>().seesEmployees;
    final items = _expanded ? group.items : group.items.take(_preview).toList();
    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(group.label, style: textTheme.titleSmall)),
              Text('${group.total}', style: textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: StbSpace.s1),
          for (final item in items)
            _ItemRow(
              item: item,
              onTap: opensFiles
                  ? () => context.push(AppRoutes.employeeFile(item.employeeId))
                  : null,
            ),
          if (group.items.length > _preview)
            TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(
                _expanded ? 'عرض أقل' : 'عرض الكل (${group.items.length})',
              ),
            ),
          if (_expanded && group.total > group.items.length)
            Text(
              'المعروض أقربها موعداً',
              textAlign: TextAlign.center,
              style: textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item, this.onTap});

  final FollowupItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final amount = item.amount;
    final due = item.dueLabel;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: StbSpace.s2),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: textTheme.labelLarge),
                  if (item.subtitle.isNotEmpty)
                    Text(item.subtitle, style: textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: StbSpace.s2),
            if (amount != null)
              Text(context.fmt.money(amount), style: textTheme.labelMedium)
            else if (due != null)
              Text(
                due,
                style: textTheme.labelMedium?.copyWith(
                  color: item.daysLeft! < 0 ? colors.danger : colors.warning,
                ),
              ),
            if (onTap != null) const Icon(LucideIcons.chevronLeft, size: 16),
          ],
        ),
      ),
    );
  }
}
