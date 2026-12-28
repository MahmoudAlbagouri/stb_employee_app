import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/month_report.dart';
import '../cubit/attendance_cubits.dart';
import 'attendance_status_ui.dart';

/// التنقل بين الشهور. السهم للأمام يتوقف عند الشهر الجاري.
class MonthSwitcher extends StatelessWidget {
  const MonthSwitcher({required this.cubit, super.key});

  final AttendanceMonthCubit cubit;

  @override
  Widget build(BuildContext context) {
    final cursor = cubit.cursor;
    return Row(
      children: [
        IconButton(
          onPressed: cubit.previousMonth,
          icon: const Icon(LucideIcons.chevronRight, size: 20),
        ),
        Expanded(
          child: Text(
            context.fmt.month(cursor.month, cursor.year),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        IconButton(
          onPressed: cursor.isCurrent ? null : cubit.nextMonth,
          icon: const Icon(LucideIcons.chevronLeft, size: 20),
        ),
      ],
    );
  }
}

class MonthSummary extends StatelessWidget {
  const MonthSummary({required this.report, super.key});

  final MonthReport report;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Expanded(
          child: StatTile(
            label: 'حضور',
            value: '${report.presentDays}/${report.workingDays}',
            icon: LucideIcons.circleCheck,
            color: colors.success,
          ),
        ),
        const SizedBox(width: StbSpace.s2),
        Expanded(
          child: StatTile(
            label: 'غياب',
            value: '${report.absentDays}',
            count: report.absentDays,
            icon: LucideIcons.circleX,
            color: colors.danger,
          ),
        ),
        const SizedBox(width: StbSpace.s2),
        Expanded(
          child: StatTile(
            label: 'تأخير',
            value: formatMinutes(report.totalLateMinutes),
            icon: LucideIcons.hourglass,
            color: colors.warning,
          ),
        ),
        const SizedBox(width: StbSpace.s2),
        Expanded(
          child: StatTile(
            label: 'إضافي',
            value: formatMinutes(report.totalOvertimeMinutes),
            icon: LucideIcons.clock,
            color: colors.accent,
          ),
        ),
      ],
    );
  }
}

class AttendanceDayTile extends StatelessWidget {
  const AttendanceDayTile({required this.day, super.key});

  final AttendanceDay day;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fmt = context.fmt;
    final hasPunches = day.checkIn != null;

    return StbCard(
      padding: const EdgeInsets.symmetric(
        horizontal: StbSpace.s4,
        vertical: StbSpace.s3,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(fmt.weekday(day.date), style: textTheme.labelLarge),
                Text(
                  hasPunches
                      ? [
                          fmt.time(day.checkIn),
                          if (day.checkOut != null) fmt.time(day.checkOut),
                        ].join(' - ')
                      : day.note ?? '—',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          StbBadge(label: day.status.label, tone: day.status.tone),
        ],
      ),
    );
  }
}
