import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/state/submit_cubit.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../requests/domain/request_decision.dart';
import '../../domain/delegation.dart';
import '../../domain/delegations_repository.dart';

class DelegationsCubit extends ResourceCubit<List<Delegation>> {
  DelegationsCubit(DelegationsRepository repository, {required bool company})
    : super(company ? repository.all : repository.mine);
}

/// تفويض الصلاحيات أثناء الإجازات: تفويضاتي، أو تفويضات الشركة لمن يعتمد
/// الإجازات ([company]) ومعها إلغاؤها قبل نهايتها.
class DelegationsPage extends StatelessWidget {
  const DelegationsPage({required this.company, super.key});

  final bool company;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => DelegationsCubit(getIt(), company: company)..load(),
    child: Scaffold(
      appBar: StbPageBar(
        title: company ? 'تفويضات الشركة' : 'تفويض الصلاحيات',
        subtitle: 'صلاحيات البدلاء أثناء الإجازات',
      ),
      body: ResourceView<DelegationsCubit, List<Delegation>>(
        isEmpty: (items) => items.isEmpty,
        empty: const EmptyView(
          title: 'لا تفويضات',
          subtitle: 'تظهر هنا حين يُختار بديل لإجازة بصلاحيات الغائب',
          icon: LucideIcons.userCog,
        ),
        builder: (context, items) => ListView.separated(
          padding: const EdgeInsets.all(StbSpace.s4),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
          itemBuilder: (context, index) => entrance(
            index,
            _DelegationCard(item: items[index], canRevoke: company),
          ),
        ),
      ),
    ),
  );
}

class _DelegationCard extends StatelessWidget {
  const _DelegationCard({required this.item, required this.canRevoke});

  final Delegation item;
  final bool canRevoke;

  Future<void> _revoke(BuildContext context) async {
    final cubit = context.read<DelegationsCubit>();
    final confirmed = await showConfirmSheet(
      context,
      title: 'إلغاء التفويض',
      message:
          'تتوقف صلاحيات ${item.toName} عن ${item.fromName} مع أول تجديد '
          'لجلسته، خلال ربع ساعة على الأكثر.',
      confirmLabel: 'إلغاء التفويض',
      confirmVariant: StbButtonVariant.danger,
    );
    if (!confirmed) return;
    final submit = SubmitCubit();
    await submit.run(() => getIt<DelegationsRepository>().revoke(item.id));
    final failure = submit.state.failure;
    await submit.close();
    if (!context.mounted) return;
    if (failure != null) {
      context.showError(failure.message);
      return;
    }
    context.showSuccess('أُلغي التفويض');
    await cubit.refresh();
  }

  String get _scope => switch (item.mode) {
    SubstituteMode.same => 'نفس صلاحيات ${item.fromName}',
    SubstituteMode.custom => '${item.permissionsCount} صلاحية محددة',
    SubstituteMode.none => 'بلا صلاحيات',
  };

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    final status = item.statusOn(fmt.today());
    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${item.toName} بدلاً من ${item.fromName}',
                  style: textTheme.labelLarge,
                ),
              ),
              StbBadge(
                label: status.label,
                tone: switch (status) {
                  DelegationStatus.running => StbTone.success,
                  DelegationStatus.upcoming => StbTone.info,
                  DelegationStatus.ended => StbTone.neutral,
                  DelegationStatus.revoked => StbTone.danger,
                },
              ),
            ],
          ),
          const SizedBox(height: StbSpace.s1),
          Text(
            '${fmt.day(item.startDate)} ← ${fmt.day(item.endDate)}',
            style: textTheme.bodySmall,
          ),
          Text(
            [
              _scope,
              if (item.grantedByName != null) 'منحه ${item.grantedByName}',
            ].join(' · '),
            style: textTheme.bodySmall,
          ),
          if (canRevoke && status.canRevoke) ...[
            const SizedBox(height: StbSpace.s3),
            StbButton(
              label: 'إلغاء التفويض',
              variant: StbButtonVariant.ghost,
              onPressed: () => _revoke(context),
            ),
          ],
        ],
      ),
    );
  }
}
