import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../attendance/domain/today_attendance.dart';
import '../../../attendance/presentation/cubit/attendance_cubits.dart';
import '../../../attendance/presentation/widgets/attendance_status_ui.dart';

/// ملخص حضور اليوم، والضغط عليه يفتح صفحة البصمة.
class TodaySummaryCard extends StatelessWidget {
  const TodaySummaryCard({super.key});

  String _subtitle(BuildContext context, TodayAttendance today) {
    if (!today.hasCheckedIn) return 'لم تسجّل حضورك بعد';
    final fmt = context.fmt;
    final checkOut = today.checkOut;
    return checkOut == null
        ? 'حضور ${fmt.time(today.checkIn)}'
        : 'حضور ${fmt.time(today.checkIn)} · انصراف ${fmt.time(checkOut)}';
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TodayAttendanceCubit, ResourceState<TodayAttendance>>(
      builder: (context, state) {
        final today = state.dataOrNull;
        if (today == null) return const SizedBox(height: 82);

        final colors = context.colors;
        final textTheme = Theme.of(context).textTheme;
        return StbCard(
          onTap: () => context.go(AppRoutes.attendance),
          child: Row(
            children: [
              StbIconTile(
                icon: LucideIcons.fingerprint,
                color: colors.accent,
                size: 48,
              ),
              const SizedBox(width: StbSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('حضور اليوم', style: textTheme.labelLarge),
                    Text(_subtitle(context, today), style: textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: StbSpace.s2),
              today.status.badge(isToday: true),
            ],
          ),
        );
      },
    );
  }
}
