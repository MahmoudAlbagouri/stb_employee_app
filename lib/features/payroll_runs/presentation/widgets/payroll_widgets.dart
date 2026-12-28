import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/payroll_run.dart';

extension PayrollRunUi on PayrollRun {
  StbTone get tone => isDisbursed ? StbTone.success : StbTone.warning;
  String get statusLabel => isDisbursed ? 'تم الصرف' : 'مسودة';
}

/// مسير في القائمة: شهره، حالته، وصافيه.
class PayrollRunTile extends StatelessWidget {
  const PayrollRunTile({required this.run, required this.onTap, super.key});

  final PayrollRun run;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    return StbCard(
      onTap: onTap,
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Row(
        children: [
          StbIconTile(
            icon: LucideIcons.calendarDays,
            color: run.isDisbursed ? colors.success : colors.warning,
          ),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fmt.month(run.month, run.year),
                  style: textTheme.labelLarge,
                ),
                Text(
                  '${run.employees} موظف · ${fmt.money(run.totalNet)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          StbBadge(
            label: run.statusLabel,
            tone: run.tone,
            pulse: !run.isDisbursed,
          ),
        ],
      ),
    );
  }
}

/// رأس المسير: الصافي الإجمالي وما حوله.
class PayrollSummaryCard extends StatelessWidget {
  const PayrollSummaryCard({required this.run, super.key});

  final PayrollRun run;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    const white = TextStyle(color: Colors.white);
    return StbCard(
      gradient: context.colors.gradientPrimary,
      padding: const EdgeInsets.all(StbSpace.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'صافي الرواتب',
                  style: textTheme.bodyMedium?.merge(white),
                ),
              ),
              StbBadge(label: run.statusLabel, tone: run.tone),
            ],
          ),
          const SizedBox(height: StbSpace.s1),
          CountUpMoney(
            run.totalNet,
            style: textTheme.headlineMedium?.merge(white),
          ),
          const SizedBox(height: StbSpace.s3),
          Text(
            '${run.employees} موظف · خصومات ${fmt.money(run.totalDeductions)}',
            style: textTheme.bodySmall?.copyWith(color: Colors.white70),
          ),
          if (run.isDisbursed)
            Text(
              'صُرف ${fmt.dateTime(run.disbursedAt)}'
              '${run.disbursedBy == null ? '' : ' · ${run.disbursedBy}'}',
              style: textTheme.bodySmall?.copyWith(color: Colors.white70),
            ),
        ],
      ),
    );
  }
}

/// بند موظف: صافيه، وتحته من أين جاء.
class PayrollLineTile extends StatelessWidget {
  const PayrollLineTile({required this.line, super.key});

  final PayrollLine line;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    final subtitle = [?line.employeeCode, ?line.department].join(' · ');
    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StbAvatar(name: line.employeeName, size: 36),
              const SizedBox(width: StbSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(line.employeeName, style: textTheme.labelLarge),
                    if (subtitle.isNotEmpty)
                      Text(subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
              Text(
                fmt.money(line.net),
                style: textTheme.titleSmall?.copyWith(color: colors.accent),
              ),
            ],
          ),
          const SizedBox(height: StbSpace.s2),
          Wrap(
            spacing: StbSpace.s3,
            runSpacing: StbSpace.s1,
            children: [
              _Figure('الأساسي', fmt.money(line.basic)),
              if (line.allowances > Decimal.zero)
                _Figure('البدلات', fmt.money(line.allowances)),
              if (line.additions > Decimal.zero)
                _Figure(
                  'إضافات',
                  '+${fmt.money(line.additions)}',
                  colors.success,
                ),
              if (line.deductions > Decimal.zero)
                _Figure(
                  'خصومات',
                  '−${fmt.money(line.deductions)}',
                  colors.danger,
                ),
              if (line.prepaid > Decimal.zero)
                _Figure('استلمه من قبل', fmt.money(line.prepaid)),
              if (line.absenceDays > 0)
                _Figure('غياب', '${line.absenceDays} يوم', colors.warning),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.label, this.value, [this.color]);

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '$label ', style: textTheme.bodySmall),
          TextSpan(
            text: value,
            style: textTheme.labelMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// اختيار شهر لإعداد مسيره: آخر 12 شهراً، بلا المُعدّ منها.
Future<({int month, int year})?> pickPayrollMonth(
  BuildContext context, {
  required Set<(int, int)> taken,
}) {
  final now = DateTime.now();
  final months = [
    for (var i = 0; i < 12; i++) DateTime(now.year, now.month - i),
  ].where((d) => !taken.contains((d.month, d.year))).toList();
  final fmt = context.fmt;

  return showModalBottomSheet<({int month, int year})>(
    context: context,
    useRootNavigator: true,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: StbSpace.s4),
            child: Text(
              'إعداد مسير شهر',
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(
              StbSpace.s4,
              StbSpace.s1,
              StbSpace.s4,
              StbSpace.s2,
            ),
            child: Text(
              'المسودة بلا أثر مالي: تراجعها ثم تؤكد صرفها، أو تحذفها وتعيدها.',
            ),
          ),
          if (months.isEmpty)
            const Padding(
              padding: EdgeInsets.all(StbSpace.s4),
              child: Text('كل الأشهر الأخيرة لها مسيرات'),
            ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final date in months)
                  ListTile(
                    leading: const Icon(LucideIcons.calendarPlus, size: 20),
                    title: Text(fmt.month(date.month, date.year)),
                    onTap: () => Navigator.pop(sheetContext, (
                      month: date.month,
                      year: date.year,
                    )),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
