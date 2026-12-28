import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../../core/routing/app_routes.dart';
import '../../domain/payroll_run.dart';
import '../cubit/payroll_runs_cubits.dart';
import '../widgets/payroll_widgets.dart';

class PayrollRunsPage extends StatelessWidget {
  const PayrollRunsPage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => PayrollRunsCubit(getIt())..load()),
      BlocProvider(create: (_) => SubmitCubit()),
    ],
    child: const _RunsView(),
  );
}

class _RunsView extends StatelessWidget {
  const _RunsView();

  Future<void> _open(BuildContext context, String id) async {
    final cubit = context.read<PayrollRunsCubit>();
    await context.push(AppRoutes.payrollRun(id));
    await cubit.refresh();
  }

  Future<void> _prepare(BuildContext context) async {
    final runs = context.read<PayrollRunsCubit>().state.dataOrNull ?? const [];
    final choice = await pickPayrollMonth(
      context,
      taken: {for (final run in runs) (run.month, run.year)},
    );
    if (choice == null || !context.mounted) return;

    String? id;
    await context.read<SubmitCubit>().run(() async {
      id = await getIt<PayrollRunsRepository>().prepare(
        month: choice.month,
        year: choice.year,
      );
    });
    if (id != null && context.mounted) await _open(context, id!);
  }

  @override
  Widget build(BuildContext context) {
    final canPrepare = context.select(
      (Capabilities capabilities) => capabilities.preparesPayroll,
    );
    return BlocConsumer<SubmitCubit, SubmitState>(
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) context.showError(failure.message);
      },
      builder: (context, submit) => Scaffold(
        appBar: const StbPageBar(
          title: 'مسيرات الرواتب',
          subtitle: 'إعداد المسير، مراجعته، وتأكيد صرفه',
        ),
        floatingActionButton: canPrepare
            ? FloatingActionButton.extended(
                backgroundColor: context.colors.accent,
                foregroundColor: context.colors.onAccent,
                onPressed: submit.isSubmitting ? null : () => _prepare(context),
                icon: submit.isSubmitting
                    ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: context.colors.onAccent,
                        ),
                      )
                    : const Icon(LucideIcons.calendarPlus, size: 20),
                label: const Text('إعداد مسير'),
              )
            : null,
        body: ResourceView<PayrollRunsCubit, List<PayrollRun>>(
          isEmpty: (runs) => runs.isEmpty,
          empty: const EmptyView(
            title: 'لا مسيرات بعد',
            subtitle: 'أعدّ مسير الشهر، ثم راجعه وأكّد صرفه',
            icon: LucideIcons.wallet,
          ),
          builder: (context, runs) => ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              StbSpace.s4,
              StbSpace.s2,
              StbSpace.s4,
              96,
            ),
            itemCount: runs.length,
            separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
            itemBuilder: (context, index) => entrance(
              index,
              PayrollRunTile(
                run: runs[index],
                onTap: () => _open(context, runs[index].id),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
