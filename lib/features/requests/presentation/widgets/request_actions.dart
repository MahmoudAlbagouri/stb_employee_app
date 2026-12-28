import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../approvals/presentation/cubit/approvals_cubit.dart';
import '../../domain/request_decision.dart';
import '../../domain/request_detail.dart';
import '../../domain/request_item.dart';
import '../../domain/requests_repository.dart';
import '../cubit/request_detail_cubit.dart';
import '../cubit/requests_list_cubit.dart';
import 'decision_sheet.dart';

/// ما يفعله المستخدم بالطلب المعروض: القرار، إلغاء الاعتماد، تسليم السلفة، أو
/// سحب استقالته. السيرفر يقول ما له، والتطبيق يعرضه.
class RequestActions extends StatefulWidget {
  const RequestActions({super.key});

  @override
  State<RequestActions> createState() => _RequestActionsState();
}

class _RequestActionsState extends State<RequestActions> {
  String? _running;

  RequestsRepository get _repository => getIt<RequestsRepository>();

  /// ينفّذ ويعرض النتيجة، ثم يحدّث ما تتشاركه الشاشات.
  Future<void> _run(
    String key,
    Future<RequestDetail?> Function() action,
    String message,
  ) async {
    final detailCubit = context.read<RequestDetailCubit>();
    final approvals = context.read<ApprovalsCubit>();
    final mine = context.read<MyRequestsCubit>();
    setState(() => _running = key);
    try {
      final updated = await action();
      if (updated == null) {
        await detailCubit.refresh();
      } else {
        detailCubit.replace(updated);
      }
      if (mounted) context.showSuccess(message);
    } on Object catch (error) {
      // بُتّ فيه من غيره أو تغيّرت أرقامه: يُعرض السبب وآخر حالة
      if (mounted) context.showError(toFailure(error).message);
      await detailCubit.refresh();
    } finally {
      if (mounted) setState(() => _running = null);
      unawaited(approvals.refresh());
      unawaited(mine.refresh());
    }
  }

  Future<void> _decide(RequestDetail detail, {required bool approve}) async {
    final decision = await showDecisionSheet(
      context,
      subject: DecisionSubject.ofDetail(detail),
      approve: approve,
    );
    if (decision == null || !mounted) return;
    await _run(
      approve ? 'approve' : 'reject',
      () => _repository.decide(detail.kind, detail.id, decision),
      approve ? 'تم اعتماد الطلب' : 'تم رفض الطلب',
    );
  }

  Future<void> _reopen(RequestDetail detail) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'إلغاء الاعتماد',
      message: 'يعود الطلب مرفوضاً، ويُلغى تفويض البديل إن وُجد. هل تتابع؟',
      confirmLabel: 'إلغاء الاعتماد',
      confirmVariant: StbButtonVariant.danger,
    );
    if (!confirmed || !mounted) return;
    await _run(
      'reopen',
      () => _repository.decide(
        detail.kind,
        detail.id,
        const RequestDecision(approve: false),
      ),
      'أُلغي الاعتماد',
    );
  }

  Future<void> _disburse(RequestDetail detail) async {
    final confirmed = await showConfirmSheet(
      context,
      title: 'تسليم السلفة',
      message:
          'تؤكد أن ${detail.employee.name} استلم المبلغ الآن. يُخصم من راتبه '
          'في شهر السداد.',
      confirmLabel: 'تأكيد التسليم',
    );
    if (!confirmed || !mounted) return;
    await _run('disburse', () async {
      await _repository.disburseAdvance(detail.id);
      return null;
    }, 'سُجّل تسليم السلفة');
  }

  Future<void> _withdraw(RequestDetail detail) async {
    final attendance = detail.kind == RequestKind.attendance;
    final confirmed = await showConfirmSheet(
      context,
      title: attendance ? 'إلغاء طلب الحضور' : 'سحب طلب الاستقالة',
      message: 'سيُلغى طلبك المعلّق. هل تريد المتابعة؟',
      confirmLabel: 'سحب الطلب',
      confirmVariant: StbButtonVariant.danger,
    );
    if (!confirmed || !mounted) return;
    await _run('withdraw', () async {
      if (attendance) {
        await _repository.cancelAttendance(detail.id);
        return _repository.detail(detail.kind, detail.id);
      }
      await _repository.cancelResignation();
      return null;
    }, attendance ? 'أُلغي الطلب' : 'تم سحب طلب الاستقالة');
  }

  @override
  Widget build(BuildContext context) {
    final detail = context.watch<RequestDetailCubit>().state.dataOrNull;
    final capabilities = context.watch<Capabilities>();
    if (detail == null) return const SizedBox.shrink();

    final isMine = capabilities.session.employeeId == detail.employee.id;
    final buttons = [
      if (detail.canDecide) ...[
        _button(
          'approve',
          'اعتماد',
          LucideIcons.check,
          StbButtonVariant.success,
          () => _decide(detail, approve: true),
        ),
        _button(
          'reject',
          'رفض',
          LucideIcons.x,
          StbButtonVariant.danger,
          () => _decide(detail, approve: false),
        ),
      ] else ...[
        if (detail.isUnpaidAdvance && capabilities.approvesAdvances)
          _button(
            'disburse',
            'تسليم السلفة',
            LucideIcons.handCoins,
            StbButtonVariant.primary,
            () => _disburse(detail),
          ),
        if (detail.canReopen)
          _button(
            'reopen',
            'إلغاء الاعتماد',
            LucideIcons.undo2,
            StbButtonVariant.ghost,
            () => _reopen(detail),
          ),
      ],
      if (isMine &&
          (detail.kind == RequestKind.resignation ||
              detail.kind == RequestKind.attendance) &&
          detail.status == RequestStatus.pending)
        _button(
          'withdraw',
          'سحب الطلب',
          LucideIcons.undo2,
          StbButtonVariant.ghost,
          () => _withdraw(detail),
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();

    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface2,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(StbSpace.s3),
          child: Row(
            children: [
              for (final (index, button) in buttons.indexed) ...[
                if (index > 0) const SizedBox(width: StbSpace.s3),
                Expanded(child: button),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(
    String key,
    String label,
    IconData icon,
    StbButtonVariant variant,
    VoidCallback onPressed,
  ) => StbButton(
    label: label,
    icon: icon,
    variant: variant,
    isLoading: _running == key,
    onPressed: _running == null ? onPressed : null,
  );
}
