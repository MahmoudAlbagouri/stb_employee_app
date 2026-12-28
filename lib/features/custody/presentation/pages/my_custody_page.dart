import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/custody_item.dart';
import '../../domain/custody_repository.dart';

class MyCustodyCubit extends ResourceCubit<List<CustodyItem>> {
  MyCustodyCubit(CustodyRepository repository) : super(repository.mine);
}

/// عهدتي: ما سلّمته الشركة لي، والإقرار باستلامه (مرة واحدة ويثبت وقته).
class MyCustodyPage extends StatelessWidget {
  const MyCustodyPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MyCustodyCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'عهدتي',
        subtitle: 'ما سلّمته الشركة لك وإقرارك باستلامه',
      ),
      body: ResourceView<MyCustodyCubit, List<CustodyItem>>(
        isEmpty: (items) => items.isEmpty,
        empty: const EmptyView(
          title: 'لا عهد مسجّلة لك',
          subtitle: 'تظهر هنا الأجهزة والمفاتيح وغيرها حين تُسلَّم لك',
          icon: LucideIcons.packageCheck,
        ),
        builder: (context, items) => ListView.separated(
          padding: const EdgeInsets.all(StbSpace.s4),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
          itemBuilder: (context, index) =>
              entrance(index, _CustodyCard(item: items[index])),
        ),
      ),
    ),
  );
}

class _CustodyCard extends StatefulWidget {
  const _CustodyCard({required this.item});

  final CustodyItem item;

  @override
  State<_CustodyCard> createState() => _CustodyCardState();
}

class _CustodyCardState extends State<_CustodyCard> {
  bool _busy = false;

  Future<void> _acknowledge() async {
    final cubit = context.read<MyCustodyCubit>();
    final confirmed = await showConfirmSheet(
      context,
      title: 'إقرار باستلام عهدة',
      message:
          'أقرّ باستلام «${widget.item.name}» بالحالة المسجّلة، وأتعهد '
          'بإعادتها عند طلبها أو عند نهاية خدمتي.',
      confirmLabel: 'أقرّ',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    final submit = SubmitCubit();
    await submit.run(
      () => getIt<CustodyRepository>().acknowledge(widget.item.id),
    );
    final failure = submit.state.failure;
    await submit.close();
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure != null) {
      context.showError(failure.message);
      return;
    }
    context.showSuccess('سُجّل إقرارك');
    await cubit.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    final open = item.status == CustodyStatus.issued;
    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(item.name, style: textTheme.labelLarge)),
              StbBadge(
                label: item.overdue ? 'تجاوزت موعد إرجاعها' : item.statusText,
                tone: switch (item.status) {
                  _ when item.overdue => StbTone.danger,
                  CustodyStatus.issued => StbTone.info,
                  CustodyStatus.returned => StbTone.neutral,
                  CustodyStatus.lost => StbTone.danger,
                },
              ),
            ],
          ),
          const SizedBox(height: StbSpace.s1),
          Text(
            [
              item.categoryLabel,
              if (item.serialNumber != null) item.serialNumber!,
            ].join(' · '),
            style: textTheme.bodySmall,
          ),
          Text(
            [
              'سُلّمت ${fmt.day(item.issuedOn)}',
              if (open && item.expectedReturnOn != null)
                'تُعاد ${fmt.day(item.expectedReturnOn)}',
              if (!open && item.closedOn != null)
                'أُغلقت ${fmt.day(item.closedOn)}',
            ].join(' · '),
            style: textTheme.bodySmall,
          ),
          if (open && item.acknowledgedAt != null)
            Text(
              'أقررت باستلامها ${fmt.dateTime(item.acknowledgedAt)}',
              style: textTheme.bodySmall,
            ),
          if (item.needsAcknowledgement) ...[
            const SizedBox(height: StbSpace.s3),
            StbButton(
              label: 'أقرّ باستلامها',
              icon: LucideIcons.packageCheck,
              isLoading: _busy,
              onPressed: _busy ? null : _acknowledge,
            ),
          ],
        ],
      ),
    );
  }
}
