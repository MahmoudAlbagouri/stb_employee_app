import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../attendance/presentation/widgets/attendance_status_ui.dart';
import '../../../requests/presentation/widgets/requests_filters.dart';
import '../../domain/team_day.dart';

class TeamAttendanceCubit extends ResourceCubit<List<TeamDayRow>> {
  TeamAttendanceCubit(TeamAttendanceRepository repository, DateTime today)
    : this._(repository, _DayBox(today));

  TeamAttendanceCubit._(TeamAttendanceRepository repository, this._box)
    : super(() => repository.day(_box.day));

  final _DayBox _box;

  DateTime get day => _box.day;

  Future<void> show(DateTime day) async {
    _box.day = day;
    await load();
  }
}

class _DayBox {
  _DayBox(this.day);

  DateTime day;
}

/// حضور موظفي الفروع التي أراها في يوم: من حضر، ومن تأخر، ومن غاب.
class TeamAttendancePage extends StatelessWidget {
  const TeamAttendancePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        TeamAttendanceCubit(getIt(), context.fmt.today())..load(),
    child: const _View(),
  );
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  TeamDayGroup? _group;

  Future<void> _pickDay(TeamAttendanceCubit cubit) async {
    final now = context.fmt.today();
    final day = await showDatePicker(
      context: context,
      initialDate: cubit.day,
      firstDate: DateTime(now.year - 1),
      lastDate: now,
    );
    if (day != null) await cubit.show(day);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<TeamAttendanceCubit>();
    final rows = cubit.state.dataOrNull ?? const <TeamDayRow>[];
    final counts = {
      for (final group in TeamDayGroup.values)
        group: rows.where((row) => row.group == group).length,
    };
    return Scaffold(
      appBar: StbPageBar(
        title: 'حضور الموظفين',
        subtitle: context.fmt.weekday(cubit.day),
        actions: [
          IconButton(
            tooltip: 'اختيار اليوم',
            onPressed: () => _pickDay(cubit),
            icon: const Icon(LucideIcons.calendarDays, size: 20),
          ),
        ],
      ),
      body: Column(
        children: [
          FilterChips<TeamDayGroup>(
            values: TeamDayGroup.values,
            label: (group) => '${group.label} (${counts[group]})',
            allLabel: 'الكل (${rows.length})',
            selected: _group,
            onChanged: (group) => setState(() => _group = group),
          ),
          Expanded(
            child: ResourceView<TeamAttendanceCubit, List<TeamDayRow>>(
              builder: (context, rows) {
                final shown = [
                  for (final row in rows)
                    if (_group == null || row.group == _group) row,
                ];
                if (shown.isEmpty) {
                  return const EmptyView(
                    title: 'لا أحد هنا',
                    icon: LucideIcons.usersRound,
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(StbSpace.s4),
                  itemCount: shown.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: StbSpace.s2),
                  itemBuilder: (context, index) => entrance(
                    index,
                    _Row(
                      shown[index],
                      isToday: cubit.day == context.fmt.today(),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.row, {required this.isToday});

  final TeamDayRow row;
  final bool isToday;

  String _times(CompanyFormat fmt) {
    if (row.checkIn == null) return row.note ?? row.shiftName ?? '';
    final out = row.checkOut == null || row.checkOut == row.checkIn
        ? ''
        : ' · انصراف ${fmt.time(row.checkOut)}';
    return 'حضور ${fmt.time(row.checkIn)}$out';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final times = _times(context.fmt);
    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Row(
        children: [
          StbAvatar(name: row.name, size: 36),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.name, style: textTheme.labelLarge),
                if (times.isNotEmpty) Text(times, style: textTheme.bodySmall),
                if (row.lateMinutes > 0)
                  Text(
                    'تأخر ${formatMinutes(row.lateMinutes)}',
                    style: textTheme.labelSmall,
                  ),
              ],
            ),
          ),
          row.status.badge(isToday: isToday),
        ],
      ),
    );
  }
}
