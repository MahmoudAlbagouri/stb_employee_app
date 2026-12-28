import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../domain/payslip.dart';
import '../../domain/payslips_repository.dart';

class PayslipsCubit extends ResourceCubit<List<PayslipSummary>> {
  PayslipsCubit(PayslipsRepository repository) : super(repository.list);
}

class PayslipsPage extends StatelessWidget {
  const PayslipsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PayslipsCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(
        title: 'قسائم الراتب',
        subtitle: 'تظهر القسيمة بعد تأكيد صرف المسير',
      ),
      body: ResourceView<PayslipsCubit, List<PayslipSummary>>(
        isEmpty: (items) => items.isEmpty,
        empty: const EmptyView(
          title: 'لا توجد قسائم بعد',
          icon: LucideIcons.receiptText,
        ),
        builder: (context, items) => ListView.separated(
          padding: const EdgeInsets.all(StbSpace.s4),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s3),
          itemBuilder: (context, index) =>
              entrance(index, _PayslipTile(item: items[index])),
        ),
      ),
    ),
  );
}

class _PayslipTile extends StatelessWidget {
  const _PayslipTile({required this.item});

  final PayslipSummary item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final fmt = context.fmt;
    return StbCard(
      onTap: () => context.push(AppRoutes.payslip(item.id)),
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Row(
        children: [
          StbIconTile(icon: LucideIcons.receiptText, color: colors.accent),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fmt.month(item.month, item.year),
                  style: textTheme.labelLarge,
                ),
                Text(
                  'صرف في ${fmt.day(item.paymentDate)}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            fmt.money(item.netSalary),
            style: textTheme.titleSmall?.copyWith(color: colors.accent),
          ),
          const SizedBox(width: StbSpace.s1),
          Icon(LucideIcons.chevronLeft, size: 18, color: colors.textMuted),
        ],
      ),
    );
  }
}
