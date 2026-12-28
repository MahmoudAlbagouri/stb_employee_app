import 'package:flutter/material.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';

/// شريط اختيار واحد من قائمة، أوله «الكل».
class FilterChips<T> extends StatelessWidget {
  const FilterChips({
    required this.values,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.allLabel = 'الكل',
    super.key,
  });

  final List<T> values;
  final String Function(T value) label;

  /// `null` = الكل
  final T? selected;
  final ValueChanged<T?> onChanged;
  final String allLabel;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 48,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: StbSpace.page,
      children: [
        _chip(context, allLabel, null),
        for (final value in values) _chip(context, label(value), value),
      ],
    ),
  );

  Widget _chip(BuildContext context, String text, T? value) {
    final colors = context.colors;
    final isSelected = selected == value;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: StbSpace.s2),
      child: ChoiceChip(
        label: Text(text),
        selected: isSelected,
        showCheckmark: false,
        onSelected: (_) => onChanged(value),
        selectedColor: colors.accent.withValues(alpha: 0.14),
        backgroundColor: colors.surface2,
        side: BorderSide(color: isSelected ? colors.accent : colors.border),
        labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: isSelected ? colors.accent : colors.textSecondary,
        ),
      ),
    );
  }
}
