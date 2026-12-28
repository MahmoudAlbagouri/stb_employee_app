import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../../core/device/device_auth.dart';
import '../../domain/payroll_run.dart';
import '../cubit/payroll_runs_cubits.dart';
import '../widgets/payroll_review_card.dart';
import '../widgets/payroll_widgets.dart';

class PayrollRunPage extends StatelessWidget {
  const PayrollRunPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => PayrollRunCubit(getIt(), id)..load()),
      // كسول: لا يُطلب إلا لمسودة تعرض مراجعتها
      BlocProvider(create: (_) => PayrollReviewCubit(getIt(), id)..load()),
      BlocProvider(create: (_) => SubmitCubit()),
    ],
    child: Scaffold(
      appBar: const StbPageBar(title: 'مسير الرواتب'),
      body: ResourceView<PayrollRunCubit, PayrollRunDetail>(
        builder: (context, detail) => _RunBody(detail: detail),
      ),
    ),
  );
}

class _RunBody extends StatelessWidget {
  const _RunBody({required this.detail});

  final PayrollRunDetail detail;

  PayrollRun get _run => detail.run;

  Future<void> _disburse(BuildContext context) async {
    final fmt = context.fmt;
    final submit = context.read<SubmitCubit>();
    final cubit = context.read<PayrollRunCubit>();
    final month = fmt.month(_run.month, _run.year);
    final blockers =
        context.read<PayrollReviewCubit>().state.dataOrNull?.blockers ?? 0;

    final confirmed = await showConfirmSheet(
      context,
      title: 'تأكيد صرف رواتب $month',
      message:
          '${_run.employees} موظف بصافي ${fmt.money(_run.totalNet)}.\n'
          '${blockers > 0 ? 'في المراجعة $blockers يحتاج حلاً قبل الصرف.\n' : ''}'
          'تُرقَّم أقساط القروض والخصومات ويُقفل المسير، ولا رجوع بعد التأكيد.',
      confirmLabel: 'تأكيد الصرف',
      confirmVariant: StbButtonVariant.success,
    );
    if (!confirmed) return;
    // الضغطة الخاطئة أو جوال في يد غير صاحبه: بصمة أو قفل الجوال قبل المال
    final verified = await getIt<DeviceAuth>().confirm('أكّد صرف رواتب $month');
    if (!verified) {
      if (context.mounted) context.showError('لم يُتحقق من هويتك، فلم يُصرف');
      return;
    }

    await submit.run(() => getIt<PayrollRunsRepository>().disburse(_run.id));
    if (submit.state.status != SubmitStatus.succeeded) return;
    if (context.mounted) context.showSuccess('تم صرف رواتب $month');
    await cubit.refresh();
  }

  Future<void> _deleteDraft(BuildContext context) async {
    final submit = context.read<SubmitCubit>();
    final month = context.fmt.month(_run.month, _run.year);
    final confirmed = await showConfirmSheet(
      context,
      title: 'حذف مسودة $month',
      message: 'تُحذف المسودة بكل بنودها، ويمكن إعداد الشهر من جديد بعدها.',
      confirmLabel: 'حذف المسودة',
      confirmVariant: StbButtonVariant.danger,
    );
    if (!confirmed) return;

    await submit.run(() => getIt<PayrollRunsRepository>().deleteDraft(_run.id));
    if (submit.state.status != SubmitStatus.succeeded || !context.mounted) {
      return;
    }
    context
      ..showSuccess('حُذفت المسودة')
      ..pop();
  }

  @override
  Widget build(BuildContext context) {
    final capabilities = context.watch<Capabilities>();
    final textTheme = Theme.of(context).textTheme;
    final isDraft = !_run.isDisbursed;

    return BlocConsumer<SubmitCubit, SubmitState>(
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) context.showError(failure.message);
      },
      builder: (context, submit) => ListView(
        padding: const EdgeInsets.fromLTRB(
          StbSpace.s4,
          StbSpace.s2,
          StbSpace.s4,
          StbSpace.s8,
        ),
        children: [
          ...staggered([
            Text(
              context.fmt.month(_run.month, _run.year),
              style: textTheme.titleLarge,
            ),
            Padding(
              padding: const EdgeInsets.only(top: StbSpace.s3),
              child: PayrollSummaryCard(run: _run),
            ),
            if (isDraft)
              const Padding(
                padding: EdgeInsets.only(top: StbSpace.s3),
                child: PayrollReviewCard(),
              ),
            if (isDraft && capabilities.preparesPayroll)
              Padding(
                padding: const EdgeInsets.only(top: StbSpace.s4),
                child: StbButton(
                  label: 'تأكيد الصرف',
                  icon: LucideIcons.badgeCheck,
                  variant: StbButtonVariant.success,
                  isLoading: submit.isSubmitting,
                  onPressed: () => _disburse(context),
                ),
              ),
            if (isDraft && capabilities.deletesPayrollDrafts)
              Padding(
                padding: const EdgeInsets.only(top: StbSpace.s2),
                child: StbButton(
                  label: 'حذف المسودة لإعادة إعدادها',
                  icon: LucideIcons.trash2,
                  variant: StbButtonVariant.ghost,
                  onPressed: submit.isSubmitting
                      ? null
                      : () => _deleteDraft(context),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: StbSpace.s6),
              child: SectionTitle('الموظفون (${detail.lines.length})'),
            ),
          ]),
          for (final (index, line) in detail.lines.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: StbSpace.s2),
              child: entrance(index, PayrollLineTile(line: line)),
            ),
        ],
      ),
    );
  }
}
