import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/arabic_plural.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/leave_types.dart';
import 'eligibility_gate.dart';

/// 1 ← «يوم واحد»، 12 ← «12 يوماً»، 2.5 ← «2.5 يوم»
String leaveDaysLabel(Decimal days) {
  final whole = days.truncate();
  return days == whole
      ? daysLabel(whole.toBigInt().toInt())
      : '${days.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '')} يوم';
}

/// نوع الإجازة من أنواع الشركة.
class LeaveTypeField extends StatelessWidget {
  const LeaveTypeField({
    required this.types,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final List<LeaveTypeOption> types;
  final LeaveTypeOption? value;
  final ValueChanged<LeaveTypeOption> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const StbFieldLabel('نوع الإجازة'),
      DropdownButtonFormField<String>(
        initialValue: value?.id,
        hint: const Text('اختر النوع'),
        items: [
          for (final type in types)
            DropdownMenuItem(value: type.id, child: Text(type.name)),
        ],
        validator: (id) => id == null ? 'اختر نوع الإجازة' : null,
        onChanged: (id) {
          for (final type in types) {
            if (type.id == id) onChanged(type);
          }
        },
      ),
    ],
  );
}

/// المدة: أيام كاملة، أو نصف يوم، أو ساعات — بما يسمح به النوع.
class LeaveSpanField extends StatelessWidget {
  const LeaveSpanField({
    required this.type,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final LeaveTypeOption type;
  final LeaveSpan value;
  final ValueChanged<LeaveSpan> onChanged;

  @override
  Widget build(BuildContext context) {
    final spans = LeaveSpan.allowedBy(type);
    if (spans.length < 2) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: StbSpace.s4),
      child: SegmentedButton<LeaveSpan>(
        showSelectedIcon: false,
        segments: [
          for (final span in spans)
            ButtonSegment(value: span, label: Text(span.label)),
        ],
        selected: {value},
        onSelectionChanged: (selection) => onChanged(selection.first),
      ),
    );
  }
}

/// رصيد النوع المختار قبل الإرسال. السيرفر يعدّ الأيام ويقرر.
class LeaveBalanceNotice extends StatelessWidget {
  const LeaveBalanceNotice({
    required this.type,
    required this.balance,
    required this.requestedDays,
    super.key,
  });

  final LeaveTypeOption type;
  final LeaveTypeBalance? balance;

  /// أيام التقويم المطلوبة (تقريب: أنواع أيام العمل يعدّها السيرفر)
  final int? requestedDays;

  @override
  Widget build(BuildContext context) {
    final balance = this.balance;
    final eligibleFrom = balance?.eligibleFrom;
    final remaining = balance?.remainingDays;
    final requested = requestedDays;
    final lines = <String>[
      if (eligibleFrom != null)
        'يحق لك من ${context.fmt.day(eligibleFrom)}'
      else if (remaining != null)
        'المتبقي لك: ${leaveDaysLabel(remaining)}',
      if (balance?.maxTimes case final max?)
        'استعملتها ${balance!.timesUsed} من $max في مدة الخدمة',
      if (type.maxDaysPerRequest case final max?)
        'حتى ${daysLabel(max)} في الطلب',
      if (type.workingDaysOnly) 'تُعدّ أيام العمل فقط',
      if (type.requiresAttachment) 'أرفق ما يثبتها',
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    final exceeds =
        eligibleFrom != null ||
        (remaining != null &&
            requested != null &&
            !type.workingDaysOnly &&
            Decimal.fromInt(requested) > remaining);
    return Padding(
      padding: const EdgeInsets.only(top: StbSpace.s3),
      child: NoticeCard(
        icon: LucideIcons.calendarCheck,
        tone: exceeds ? StbTone.warning : StbTone.info,
        text: lines.join(' · '),
      ),
    );
  }
}
