import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../domain/stock_transfer.dart';

class TransfersCubit extends ResourceCubit<List<StockTransfer>> {
  TransfersCubit(TransfersRepository repository) : super(repository.inTransit);
}

class TransferCubit extends ResourceCubit<TransferDetail> {
  TransferCubit(TransfersRepository repository, String id)
    : super(() => repository.transfer(id));
}

String _qty(num value) =>
    value == value.roundToDouble() ? '${value.toInt()}' : '$value';

/// تحويلات في الطريق: يستلمها مسؤول المخزن المستلِم من جواله.
class TransfersPage extends StatelessWidget {
  const TransfersPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => TransfersCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'استلام التحويلات',
        subtitle: 'بضاعة خرجت من مخزن ولم تُستلم بعد',
      ),
      body: ResourceView<TransfersCubit, List<StockTransfer>>(
        isEmpty: (transfers) => transfers.isEmpty,
        empty: const EmptyView(
          title: 'لا تحويلات في الطريق',
          icon: LucideIcons.truck,
        ),
        builder: (context, transfers) => ListView.separated(
          padding: const EdgeInsets.all(StbSpace.s4),
          itemCount: transfers.length,
          separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
          itemBuilder: (context, index) {
            final transfer = transfers[index];
            return entrance(
              index,
              StbCard(
                onTap: () async {
                  final cubit = context.read<TransfersCubit>();
                  await context.push(AppRoutes.transfer(transfer.id));
                  await cubit.refresh();
                },
                padding: const EdgeInsets.all(StbSpace.s3),
                child: _TransferHeader(transfer: transfer),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class _TransferHeader extends StatelessWidget {
  const _TransferHeader({required this.transfer});

  final StockTransfer transfer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        StbIconTile(icon: LucideIcons.arrowLeftRight, color: colors.accent),
        const SizedBox(width: StbSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${transfer.from} ← ${transfer.to}',
                style: textTheme.labelLarge,
              ),
              Text(
                '${transfer.number} · ${transfer.linesCount} صنف · '
                'أُرسل ${context.fmt.dateTime(transfer.sentAt)}',
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class TransferPage extends StatelessWidget {
  const TransferPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => TransferCubit(getIt(), id)..load()),
      BlocProvider(create: (_) => SubmitCubit()),
    ],
    child: Scaffold(
      appBar: const StbPageBar(title: 'استلام تحويل'),
      body: ResourceView<TransferCubit, TransferDetail>(
        builder: (context, detail) => _ReceiveForm(detail: detail),
      ),
    ),
  );
}

class _ReceiveForm extends StatefulWidget {
  const _ReceiveForm({required this.detail});

  final TransferDetail detail;

  @override
  State<_ReceiveForm> createState() => _ReceiveFormState();
}

class _ReceiveFormState extends State<_ReceiveForm> {
  late final _fields = {
    for (final line in widget.detail.lines)
      line.productId: TextEditingController(text: _qty(line.quantity)),
  };
  TransferShortageReason? _reason;

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  /// ما استُلم بغير الكمية المرسلة فقط؛ الفارغ أو غير الصالح = كاملاً
  Map<String, num> get _shortages => {
    for (final line in widget.detail.lines)
      if (num.tryParse(_fields[line.productId]!.text.trim()) case final value?
          when value != line.quantity && value >= 0)
        line.productId: value,
  };

  Future<void> _receive() async {
    final submit = context.read<SubmitCubit>();
    final transfer = widget.detail.transfer;
    final shortages = _shortages;
    final confirmed = await showConfirmSheet(
      context,
      title: 'استلام التحويل ${transfer.number}',
      message: shortages.isEmpty
          ? 'تدخل كل الأصناف مخزن ${transfer.to} بكمياتها المرسلة.'
          : 'تدخل البضاعة مخزن ${transfer.to}، وفي ${shortages.length} '
                'صنف كمية تختلف عن المرسلة تُسجَّل عجزاً.',
      confirmLabel: 'استلام',
    );
    if (!confirmed) return;
    await submit.run(
      () => getIt<TransfersRepository>().receive(
        transfer.id,
        received: shortages,
        shortageReason: shortages.isEmpty ? null : _reason,
      ),
    );
    if (submit.state.status != SubmitStatus.succeeded || !mounted) return;
    context
      ..showSuccess('اُستلم التحويل ودخلت البضاعة المخزن')
      ..pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return BlocConsumer<SubmitCubit, SubmitState>(
      listener: (context, state) {
        final failure = state.failure;
        if (failure != null) context.showError(failure.message);
      },
      builder: (context, submit) => ListView(
        padding: const EdgeInsets.all(StbSpace.s4),
        children: [
          StbCard(child: _TransferHeader(transfer: widget.detail.transfer)),
          const SizedBox(height: StbSpace.s5),
          const SectionTitle('الكمية المستلمة'),
          Text(
            'عدّل الكمية إن وصلت أقل من المرسلة؛ الباقي يُستلم كاملاً.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: StbSpace.s3),
          for (final line in widget.detail.lines)
            Padding(
              padding: const EdgeInsets.only(bottom: StbSpace.s3),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(line.product, style: textTheme.bodyMedium),
                        Text(
                          'أُرسل ${_qty(line.quantity)} ${line.unit}',
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 96,
                    child: TextField(
                      controller: _fields[line.productId],
                      textAlign: TextAlign.center,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      style: textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
            ),
          DropdownButtonFormField<TransferShortageReason>(
            initialValue: _reason,
            decoration: const InputDecoration(
              labelText: 'سبب العجز (إن وصل أقل)',
            ),
            items: [
              for (final reason in TransferShortageReason.values)
                DropdownMenuItem(value: reason, child: Text(reason.label)),
            ],
            onChanged: (reason) => setState(() => _reason = reason),
          ),
          const SizedBox(height: StbSpace.s4),
          StbButton(
            label: 'استلام التحويل',
            icon: LucideIcons.packageCheck,
            shine: true,
            isLoading: submit.isSubmitting,
            onPressed: _receive,
          ),
        ],
      ),
    );
  }
}
