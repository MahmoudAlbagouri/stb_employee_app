import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../domain/purchase_draft.dart';

class PurchaseDraftsCubit extends ResourceCubit<List<PurchaseDraft>> {
  PurchaseDraftsCubit(PurchasesRepository repository)
    : super(repository.drafts);
}

class PurchaseDraftCubit extends ResourceCubit<PurchaseDraftDetail> {
  PurchaseDraftCubit(PurchasesRepository repository, String id)
    : super(() => repository.draft(id));
}

/// فواتير الشراء المسودة: يراجعها المدير ويعتمدها من جواله.
class PurchasesPage extends StatelessWidget {
  const PurchasesPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PurchaseDraftsCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'اعتماد المشتريات',
        subtitle: 'فواتير شراء تنتظر الاعتماد',
      ),
      body: ResourceView<PurchaseDraftsCubit, List<PurchaseDraft>>(
        isEmpty: (drafts) => drafts.isEmpty,
        empty: const EmptyView(
          title: 'لا فواتير تنتظر الاعتماد',
          icon: LucideIcons.shoppingCart,
        ),
        builder: (context, drafts) => ListView.separated(
          padding: const EdgeInsets.all(StbSpace.s4),
          itemCount: drafts.length,
          separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
          itemBuilder: (context, index) => entrance(
            index,
            _DraftTile(
              draft: drafts[index],
              onTap: () async {
                final cubit = context.read<PurchaseDraftsCubit>();
                await context.push(AppRoutes.purchase(drafts[index].id));
                await cubit.refresh();
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class _DraftTile extends StatelessWidget {
  const _DraftTile({required this.draft, required this.onTap});

  final PurchaseDraft draft;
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
          StbIconTile(icon: LucideIcons.truck, color: colors.primaryLight),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(draft.supplier, style: textTheme.labelLarge),
                Text(
                  '${draft.warehouse} · ${draft.linesCount} صنف · '
                  '${fmt.shortDay(draft.invoiceDate)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            fmt.money(draft.total),
            style: textTheme.titleSmall?.copyWith(color: colors.accent),
          ),
        ],
      ),
    );
  }
}

class PurchaseDraftPage extends StatelessWidget {
  const PurchaseDraftPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => PurchaseDraftCubit(getIt(), id)..load()),
      BlocProvider(create: (_) => SubmitCubit()),
    ],
    child: Scaffold(
      appBar: const StbPageBar(title: 'فاتورة شراء'),
      body: ResourceView<PurchaseDraftCubit, PurchaseDraftDetail>(
        builder: (context, detail) => _DraftBody(detail: detail),
      ),
    ),
  );
}

class _DraftBody extends StatelessWidget {
  const _DraftBody({required this.detail});

  final PurchaseDraftDetail detail;

  Future<void> _approve(BuildContext context) async {
    final draft = detail.draft;
    final fmt = context.fmt;
    final submit = context.read<SubmitCubit>();
    final confirmed = await showConfirmSheet(
      context,
      title: 'اعتماد فاتورة ${draft.supplier}',
      message:
          'تدخل البضاعة مخزن ${draft.warehouse}، ويُستحق للمورد '
          '${fmt.money(draft.total)}. لا تُعدَّل بعد الاعتماد.',
      confirmLabel: 'اعتماد',
    );
    if (!confirmed) return;
    await submit.run(() => getIt<PurchasesRepository>().approve(draft.id));
    if (submit.state.status != SubmitStatus.succeeded || !context.mounted) {
      return;
    }
    context
      ..showSuccess('اعتُمدت الفاتورة ودخلت البضاعة المخزن')
      ..pop();
  }

  @override
  Widget build(BuildContext context) {
    final draft = detail.draft;
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;

    return BlocConsumer<SubmitCubit, SubmitState>(
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) context.showError(failure.message);
      },
      builder: (context, submit) => ListView(
        padding: const EdgeInsets.all(StbSpace.s4),
        children: [
          ...staggered([
            StbCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(draft.supplier, style: textTheme.titleMedium),
                  const SizedBox(height: StbSpace.s2),
                  InfoRow(label: 'المخزن', value: draft.warehouse),
                  InfoRow(label: 'التاريخ', value: fmt.day(draft.invoiceDate)),
                  if (draft.supplierReference != null)
                    InfoRow(
                      label: 'رقم فاتورة المورد',
                      value: draft.supplierReference!,
                    ),
                  if (draft.note != null)
                    InfoRow(label: 'ملاحظة', value: draft.note!),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: StbSpace.s5),
              child: SectionTitle('الأصناف'),
            ),
          ]),
          for (final line in detail.lines) _LineRow(line: line),
          const SizedBox(height: StbSpace.s4),
          StbCard(
            child: Column(
              children: [
                InfoRow(
                  label: 'قبل الضريبة',
                  value: fmt.money(detail.subtotal),
                ),
                if (detail.discountTotal != Decimal.zero)
                  InfoRow(
                    label: 'الخصم',
                    value: fmt.money(detail.discountTotal),
                  ),
                InfoRow(label: 'الضريبة', value: fmt.money(detail.taxTotal)),
                InfoRow(
                  label: 'الإجمالي',
                  value: fmt.money(draft.total),
                  isEmphasized: true,
                  valueColor: context.colors.accent,
                ),
              ],
            ),
          ),
          const SizedBox(height: StbSpace.s5),
          StbButton(
            label: 'اعتماد الفاتورة',
            icon: LucideIcons.badgeCheck,
            shine: true,
            isLoading: submit.isSubmitting,
            onPressed: () => _approve(context),
          ),
        ],
      ),
    );
  }
}

class _LineRow extends StatelessWidget {
  const _LineRow({required this.line});

  final PurchaseLine line;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    final qty = line.quantity == line.quantity.roundToDouble()
        ? '${line.quantity.toInt()}'
        : '${line.quantity}';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: StbSpace.s2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(line.product, style: textTheme.bodyMedium),
                Text(
                  '$qty ${line.unit} × ${fmt.money(line.unitPrice)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(fmt.money(line.total), style: textTheme.labelLarge),
        ],
      ),
    );
  }
}
