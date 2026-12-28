import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/dashboard_overview.dart';
import '../../domain/dashboard_repository.dart';
import '../cubit/dashboard_cubit.dart';

/// الفترة (آخر 7 / 30 / 90 يوماً أو فترة مخصصة) والفرع، كأعلى رئيسية الويب.
class DashboardFilters extends StatelessWidget {
  const DashboardFilters({
    required this.cubit,
    required this.branches,
    super.key,
  });

  final DashboardCubit cubit;
  final List<NamedId> branches;

  /// أطول فترة مخصصة يقبلها السيرفر
  static const _maxDays = 366;

  Future<void> _pickRange(BuildContext context) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final current = cubit.filter.period;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 3),
      lastDate: today,
      initialDateRange: current.isCustom
          ? DateTimeRange(start: current.from!, end: current.to!)
          : null,
      helpText: 'اختر الفترة',
    );
    if (range == null || !context.mounted) return;
    if (range.duration.inDays >= _maxDays) {
      context.showError('أطول فترة سنة واحدة');
      return;
    }
    await cubit.setPeriod(DashboardPeriod.between(range.start, range.end));
  }

  Future<void> _pickBranch(BuildContext context) async {
    final textTheme = Theme.of(context).textTheme;
    final selected = cubit.filter.branchId;
    final choice = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final option in [const NamedId('', 'كل الفروع'), ...branches])
              ListTile(
                title: Text(option.name, style: textTheme.labelLarge),
                trailing: (selected ?? '') == option.id
                    ? Icon(LucideIcons.check, color: context.colors.accent)
                    : null,
                onTap: () => Navigator.pop(sheetContext, option.id),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    await cubit.setBranch(choice.isEmpty ? null : choice);
  }

  @override
  Widget build(BuildContext context) {
    final period = cubit.filter.period;
    final branchId = cubit.filter.branchId;
    final branchName = branches
        .where((branch) => branch.id == branchId)
        .map((branch) => branch.name)
        .firstOrNull;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final days in DashboardPeriod.presets)
            _Chip(
              label: days == 7 ? 'آخر 7 أيام' : 'آخر $days يوماً',
              selected: !period.isCustom && period.days == days,
              onTap: () => cubit.setPeriod(DashboardPeriod.last(days)),
            ),
          _Chip(
            label: 'فترة مخصصة',
            icon: LucideIcons.calendarRange,
            selected: period.isCustom,
            onTap: () => _pickRange(context),
          ),
          if (branches.length > 1)
            _Chip(
              label: branchName ?? 'كل الفروع',
              icon: LucideIcons.building2,
              selected: branchId != null,
              onTap: () => _pickBranch(context),
            ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = selected ? colors.accent : colors.textSecondary;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: StbSpace.s2),
      child: ChoiceChip(
        avatar: icon == null ? null : Icon(icon, size: 14, color: color),
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
        selectedColor: colors.accent.withValues(alpha: 0.14),
        backgroundColor: colors.surface2,
        side: BorderSide(color: selected ? colors.accent : colors.border),
        labelStyle: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: color),
      ),
    );
  }
}
