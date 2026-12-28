import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/today_attendance.dart';
import '../bloc/punch_bloc.dart';
import 'attendance_status_ui.dart';
import 'punch_button.dart';

/// بطاقة حضور اليوم وزر البصمة.
class PunchPanel extends StatelessWidget {
  const PunchPanel({required this.today, super.key});

  final TodayAttendance today;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final fmt = context.fmt;
    final shift = today.shift;

    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s5),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fmt.weekday(today.date), style: textTheme.titleSmall),
                    Text(
                      shift == null
                          ? 'بلا وردية محددة'
                          : '${shift.name} · ${shift.label}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: StbMotion.base,
                child: StbBadge(
                  key: ValueKey(today.status),
                  label: today.status.label,
                  tone: today.status.tone,
                  pulse: today.hasCheckedIn && today.checkOut == null,
                ),
              ),
            ],
          ),
          const SizedBox(height: StbSpace.s2),
          PunchButton(today: today),
          _PunchCaption(today: today),
          const SizedBox(height: StbSpace.s5),
          Row(
            children: [
              _TimeCell(
                label: 'الحضور',
                value: fmt.time(today.checkIn),
                icon: LucideIcons.logIn,
                color: colors.success,
              ),
              Container(width: 1, height: 44, color: colors.border),
              _TimeCell(
                label: 'الانصراف',
                value: fmt.time(today.checkOut),
                icon: LucideIcons.logOut,
                color: colors.danger,
              ),
              Container(width: 1, height: 44, color: colors.border),
              _TimeCell(
                label: 'ساعات العمل',
                value: formatMinutes(today.minutes),
                icon: LucideIcons.clock,
                color: colors.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeCell extends StatelessWidget {
  const _TimeCell({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: StbSpace.s1),
          AnimatedSwitcher(
            duration: StbMotion.base,
            child: Text(
              value,
              key: ValueKey(value),
              style: textTheme.labelLarge,
            ),
          ),
          Text(label, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// عنوان الزر تحته: ماذا يفعل الآن، وأين، أو لماذا لا يعمل.
class _PunchCaption extends StatelessWidget {
  const _PunchCaption({required this.today});

  final TodayAttendance today;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final policy = today.mobilePunch;

    return BlocBuilder<PunchBloc, PunchState>(
      builder: (context, state) {
        final label = switch (state) {
          PunchLocating() => 'نحدد موقعك…',
          PunchSubmitting() => 'نسجّل بصمتك…',
          _ => today.hasCheckedIn ? 'بصمة انصراف' : 'بصمة حضور',
        };

        return Column(
          children: [
            AnimatedSwitcher(
              duration: StbMotion.fast,
              child: Text(
                label,
                key: ValueKey(label),
                style: textTheme.titleSmall,
              ),
            ),
            if (!policy.allowed && policy.blockedReason != null)
              Padding(
                padding: const EdgeInsets.only(top: StbSpace.s1),
                child: Text(
                  policy.blockedReason!,
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
              )
            else if (policy.branchName != null)
              Padding(
                padding: const EdgeInsets.only(top: StbSpace.s1),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(LucideIcons.mapPin, size: 12, color: colors.textMuted),
                    const SizedBox(width: StbSpace.s1),
                    Text(policy.branchName!, style: textTheme.bodySmall),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
