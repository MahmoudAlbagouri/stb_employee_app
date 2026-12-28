import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

/// حقل ساعة يفتح منتقي الوقت (بتوقيت الشركة كما يكتبه الموظف).
class TimeField extends StatelessWidget {
  const TimeField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.errorText,
    super.key,
  });

  final String label;
  final TimeOfDay? value;
  final ValueChanged<TimeOfDay> onChanged;
  final String? errorText;

  Future<void> _pick(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: value ?? TimeOfDay.now(),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final selected = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StbFieldLabel(label),
        InkWell(
          onTap: () => _pick(context),
          borderRadius: StbRadius.field,
          child: InputDecorator(
            decoration: InputDecoration(
              errorText: errorText,
              suffixIcon: Icon(LucideIcons.clock, color: colors.textMuted),
            ),
            child: Text(
              selected == null ? 'اختر الوقت' : selected.format(context),
              style: TextStyle(
                color: selected == null ? colors.textMuted : colors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
