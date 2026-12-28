import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../employees/domain/employee_ref.dart';
import '../../../employees/presentation/employee_picker.dart';
import '../../domain/message.dart';

/// اختيار جمهور الرسالة: نوعه، ثم فروعه أو أقسامه أو موظفوه.
class AudienceField extends StatelessWidget {
  const AudienceField({
    required this.kinds,
    required this.audience,
    required this.options,
    required this.employees,
    required this.reach,
    required this.onKind,
    required this.onToggle,
    required this.onEmployees,
    super.key,
  });

  final List<AudienceKind> kinds;
  final MessageAudience audience;

  /// `null` = تُحمَّل
  final List<AudienceOption>? options;
  final List<EmployeeRef> employees;
  final MessageReach? reach;
  final ValueChanged<AudienceKind> onKind;
  final ValueChanged<String> onToggle;
  final ValueChanged<List<EmployeeRef>> onEmployees;

  Future<void> _pickEmployees(BuildContext context) async {
    final picked = await pickEmployees(context, employees);
    if (picked != null) onEmployees(picked);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const StbFieldLabel('إلى'),
      if (kinds.length > 1)
        SegmentedButton<AudienceKind>(
          showSelectedIcon: false,
          segments: [
            for (final kind in kinds)
              ButtonSegment(value: kind, label: Text(kind.label)),
          ],
          selected: {audience.kind},
          onSelectionChanged: (selection) => onKind(selection.first),
        ),
      ...switch (audience.kind) {
        AudienceKind.all => const <Widget>[],
        AudienceKind.employees => _employees(context),
        AudienceKind.branches ||
        AudienceKind.departments => [_choices(context)],
      },
      _ReachLine(reach: reach),
    ],
  );

  List<Widget> _employees(BuildContext context) => [
    const SizedBox(height: StbSpace.s3),
    if (employees.isNotEmpty)
      Wrap(
        spacing: StbSpace.s2,
        runSpacing: StbSpace.s1,
        children: [
          for (final employee in employees)
            InputChip(
              label: Text(employee.name),
              onDeleted: () => onEmployees([
                for (final other in employees)
                  if (other.id != employee.id) other,
              ]),
            ),
        ],
      ),
    StbButton(
      label: employees.isEmpty ? 'اختر الموظفين' : 'تعديل الاختيار',
      icon: LucideIcons.usersRound,
      variant: StbButtonVariant.secondary,
      onPressed: () => _pickEmployees(context),
    ),
  ];

  Widget _choices(BuildContext context) {
    final options = this.options;
    if (options == null) {
      return const Padding(
        padding: EdgeInsets.all(StbSpace.s4),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: StbSpace.s3),
      child: Wrap(
        spacing: StbSpace.s2,
        runSpacing: StbSpace.s2,
        children: [
          for (final option in options)
            FilterChip(
              label: Text(option.name),
              selected: audience.ids.contains(option.id),
              onSelected: (_) => onToggle(option.id),
              selectedColor: colors.accent.withValues(alpha: 0.14),
              checkmarkColor: colors.accent,
              side: BorderSide(
                color: audience.ids.contains(option.id)
                    ? colors.accent
                    : colors.border,
              ),
            ),
        ],
      ),
    );
  }
}

class _ReachLine extends StatelessWidget {
  const _ReachLine({required this.reach});

  final MessageReach? reach;

  @override
  Widget build(BuildContext context) {
    final reach = this.reach;
    if (reach == null) return const SizedBox(height: StbSpace.s2);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: StbSpace.s3),
      child: Row(
        children: [
          Icon(LucideIcons.usersRound, size: 16, color: colors.accent),
          const SizedBox(width: StbSpace.s2),
          Expanded(
            child: Text(
              'تصل إلى ${reach.recipients} مستخدماً'
              '${reach.withoutAccount == 0 ? '' : ' · ${reach.withoutAccount} موظفاً بلا حساب دخول لن تصلهم'}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
