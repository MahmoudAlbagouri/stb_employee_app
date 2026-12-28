import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../requests/domain/request_item.dart';
import '../../../requests/presentation/widgets/decision_sheet.dart';
import '../../../requests/presentation/widgets/request_ui.dart';
import '../cubit/approvals_cubit.dart';

/// طلب ينتظر القرار: يُبتّ فيه من هنا، أو يُفتح لمرفقاته ومساره.
class ApprovalCard extends StatefulWidget {
  const ApprovalCard({required this.item, super.key});

  final RequestItem item;

  @override
  State<ApprovalCard> createState() => _ApprovalCardState();
}

class _ApprovalCardState extends State<ApprovalCard> {
  late final ApprovalsCubit _cubit = context.read<ApprovalsCubit>();

  bool? _deciding;
  bool _leaving = false;

  @override
  void dispose() {
    // التمرير قد يهدم الكارت قبل نهاية خروجه، والطلب لا يعود بعد البت فيه
    if (_leaving) _cubit.remove(widget.item);
    super.dispose();
  }

  Future<void> _decide({required bool approve}) async {
    final item = widget.item;
    final cubit = _cubit;
    final decision = await showDecisionSheet(
      context,
      subject: DecisionSubject.ofItem(item),
      approve: approve,
    );
    if (decision == null || !mounted) return;

    setState(() => _deciding = approve);
    final failure = await cubit.decide(item, decision);
    if (!mounted) {
      if (failure == null) cubit.remove(item);
      return;
    }
    if (failure != null) {
      setState(() => _deciding = null);
      context.showError(failure.message);
      return;
    }
    context.showSuccess(approve ? 'تم اعتماد الطلب' : 'تم رفض الطلب');
    if (MediaQuery.disableAnimationsOf(context)) {
      cubit.remove(item);
    } else {
      setState(() => _leaving = true);
    }
  }

  /// صفحة الطلب تحدّث القائمة بنفسها إن بُتّ فيه منها
  void _open() =>
      context.push(AppRoutes.request(widget.item.kind.name, widget.item.id));

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final item = widget.item;
    final textTheme = Theme.of(context).textTheme;
    final reason = item.reason;
    final isBusy = _deciding != null;

    final card = StbCard(
      onTap: _open,
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StbAvatar(
                name: item.employee.name,
                imageUrl: item.employee.photoUrl,
                size: 40,
              ),
              const SizedBox(width: StbSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.employee.name, style: textTheme.labelLarge),
                    Text(fmt.dateTime(item.date), style: textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(item.kind.icon, size: 18, color: item.kind.color(context)),
            ],
          ),
          const SizedBox(height: StbSpace.s3),
          Text(item.title(fmt), style: textTheme.bodyMedium),
          Text(item.subtitle(fmt), style: textTheme.bodySmall),
          if (reason != null) ...[
            const SizedBox(height: StbSpace.s1),
            Text(reason, style: textTheme.bodySmall),
          ],
          const SizedBox(height: StbSpace.s1),
          Text(
            'التفاصيل والمرفقات ومسار الاعتماد',
            style: textTheme.labelSmall?.copyWith(color: context.colors.accent),
          ),
          const SizedBox(height: StbSpace.s3),
          Row(
            children: [
              Expanded(
                child: StbButton(
                  label: 'اعتماد',
                  icon: LucideIcons.check,
                  variant: StbButtonVariant.success,
                  isLoading: _deciding == true,
                  onPressed: isBusy ? null : () => _decide(approve: true),
                ),
              ),
              const SizedBox(width: StbSpace.s2),
              Expanded(
                child: StbButton(
                  label: 'رفض',
                  icon: LucideIcons.x,
                  variant: StbButtonVariant.danger,
                  isLoading: _deciding == false,
                  onPressed: isBusy ? null : () => _decide(approve: false),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return AnimatedSize(
      duration: StbMotion.base,
      curve: StbMotion.emphasized,
      onEnd: () {
        if (_leaving) _cubit.remove(item);
      },
      child: AnimatedOpacity(
        duration: StbMotion.fast,
        opacity: _leaving ? 0 : 1,
        child: _leaving ? const SizedBox(width: double.infinity) : card,
      ),
    );
  }
}
