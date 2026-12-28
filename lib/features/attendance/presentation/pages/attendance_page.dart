import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../domain/month_report.dart';
import '../../domain/today_attendance.dart';
import '../bloc/punch_bloc.dart';
import '../cubit/attendance_cubits.dart';
import '../widgets/attendance_month_view.dart';
import '../widgets/punch_panel.dart';

class AttendancePage extends StatelessWidget {
  const AttendancePage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => getIt<AttendanceMonthCubit>()..load()),
      BlocProvider(create: (_) => getIt<PunchBloc>()),
    ],
    child: const _AttendanceView(),
  );
}

class _AttendanceView extends StatelessWidget {
  const _AttendanceView();

  Future<void> _refresh(BuildContext context) => Future.wait([
    context.read<TodayAttendanceCubit>().refresh(),
    context.read<AttendanceMonthCubit>().refresh(),
  ]);

  void _onPunch(BuildContext context, PunchState state) {
    switch (state) {
      case PunchSucceeded(:final today):
        context.read<TodayAttendanceCubit>().replace(today);
        context.read<AttendanceMonthCubit>().refresh();
        context.showSuccess('تم تسجيل بصمتك');
      case PunchFailed(:final failure):
        context.showError(failure.message);
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const StbPageBar(title: 'الحضور والانصراف'),
      body: BlocListener<PunchBloc, PunchState>(
        listener: _onPunch,
        child: RefreshIndicator(
          onRefresh: () => _refresh(context),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              StbSpace.s4,
              StbSpace.s2,
              StbSpace.s4,
              StbSpace.s6,
            ),
            children: staggered(const [_TodaySection(), _MonthSection()]),
          ),
        ),
      ),
    );
  }
}

class _TodaySection extends StatelessWidget {
  const _TodaySection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TodayAttendanceCubit, ResourceState<TodayAttendance>>(
      builder: (context, state) => switch (state) {
        ResourceLoading() => const SizedBox(
          height: 380,
          child: LoadingSkeleton(itemCount: 1, itemHeight: 340),
        ),
        ResourceFailed(:final failure) => ErrorView(
          failure: failure,
          onRetry: context.read<TodayAttendanceCubit>().load,
        ),
        ResourceLoaded(:final data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PunchPanel(today: data),
            const SizedBox(height: StbSpace.s2),
            // تصحيح بصمة نسيتها، أو إذن، أو مأمورية، أو إضافي
            StbButton(
              label: 'نسيت البصمة أو خرجت بإذن؟ اطلبها',
              icon: LucideIcons.filePen,
              variant: StbButtonVariant.ghost,
              onPressed: () => context.push(AppRoutes.newAttendance),
            ),
          ],
        ),
      },
    );
  }
}

class _MonthSection extends StatelessWidget {
  const _MonthSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AttendanceMonthCubit, ResourceState<MonthReport>>(
      builder: (context, state) {
        final cubit = context.read<AttendanceMonthCubit>();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: StbSpace.s4),
            MonthSwitcher(cubit: cubit),
            const SizedBox(height: StbSpace.s2),
            switch (state) {
              ResourceLoading() => const SizedBox(
                height: 240,
                child: LoadingSkeleton(itemCount: 2),
              ),
              ResourceFailed(:final failure) => ErrorView(
                failure: failure,
                onRetry: cubit.load,
              ),
              ResourceLoaded(:final data) => _MonthContent(report: data),
            },
          ],
        );
      },
    );
  }
}

class _MonthContent extends StatelessWidget {
  const _MonthContent({required this.report});

  final MonthReport report;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonthSummary(report: report),
        const SizedBox(height: StbSpace.s4),
        if (report.days.isEmpty)
          const Padding(
            padding: EdgeInsets.all(StbSpace.s6),
            child: Center(child: Text('لا توجد أيام في هذا الشهر بعد')),
          ),
        for (final (index, day) in report.days.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: StbSpace.s2),
            child: entrance(index, AttendanceDayTile(day: day)),
          ),
      ],
    );
  }
}
