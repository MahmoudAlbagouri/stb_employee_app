import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../delegations/domain/delegations_repository.dart';
import '../../../delegations/presentation/widgets/substitute_picker.dart';
import '../../domain/request_decision.dart';
import '../../domain/request_detail.dart';
import '../../domain/request_item.dart';

/// ما يُقرَّر فيه، من بطاقة في قائمة أو من صفحة الطلب.
class DecisionSubject {
  const DecisionSubject({
    required this.kind,
    required this.employeeId,
    required this.employeeName,
    this.capacity,
    this.onBehalfOf,
    this.from,
    this.to,
    this.substitute,
  });

  factory DecisionSubject.ofItem(RequestItem item) => DecisionSubject(
    kind: item.kind,
    employeeId: item.employee.id,
    employeeName: item.employee.name,
    from: item.startDate,
    to: item.endDate,
  );

  factory DecisionSubject.ofDetail(RequestDetail detail) {
    final substitute = detail.substitute;
    return DecisionSubject(
      kind: detail.kind,
      employeeId: detail.employee.id,
      employeeName: detail.employee.name,
      capacity: detail.capacity,
      onBehalfOf: detail.onBehalfOf,
      from: detail.from,
      to: detail.to,
      substitute: substitute == null
          ? null
          : SubstituteChoice(
              employeeId: substitute.id,
              name: substitute.name,
              mode: substitute.mode,
              permissions: substitute.permissions.keys.toSet(),
            ),
    );
  }

  final RequestKind kind;
  final String employeeId;
  final String employeeName;
  final String? capacity;
  final String? onBehalfOf;
  final DateTime? from;
  final DateTime? to;
  final SubstituteChoice? substitute;

  /// البديل للإجازات وحدها، عند اعتمادها
  bool get takesSubstitute =>
      kind == RequestKind.leave && from != null && to != null;
}

/// نافذة القرار: ملاحظة، وسبب الرفض، والموظف البديل لإجازة تُعتمد.
/// `null` = لم يقرر.
Future<RequestDecision?> showDecisionSheet(
  BuildContext context, {
  required DecisionSubject subject,
  required bool approve,
}) => showModalBottomSheet<RequestDecision>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _DecisionSheet(subject: subject, approve: approve),
);

class _DecisionSheet extends StatefulWidget {
  const _DecisionSheet({required this.subject, required this.approve});

  final DecisionSubject subject;
  final bool approve;

  @override
  State<_DecisionSheet> createState() => _DecisionSheetState();
}

class _DecisionSheetState extends State<_DecisionSheet> {
  final _notes = TextEditingController();
  RejectReason? _reason;
  late SubstituteChoice? _substitute = widget.subject.substitute;
  bool _touchedSubstitute = false;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickSubstitute() async {
    final subject = widget.subject;
    final pick = await pickSubstitute(
      context,
      initial: _substitute,
      load: () => getIt<DelegationsRepository>().substitutes(
        employeeId: subject.employeeId,
        from: subject.from!,
        to: subject.to!,
      ),
    );
    if (pick == null || !mounted) return;
    setState(() {
      _substitute = pick.choice;
      _touchedSubstitute = true;
    });
  }

  void _confirm() {
    final notes = _notes.text.trim();
    Navigator.pop(
      context,
      RequestDecision(
        approve: widget.approve,
        notes: notes.isEmpty ? null : notes,
        reason: _reason,
        substitute: _substitute,
        setsSubstitute: _touchedSubstitute,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final subject = widget.subject;
    final approve = widget.approve;
    final behalf = subject.onBehalfOf;

    return Padding(
      // لوحة المفاتيح لا تغطي الملاحظة
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(
            StbSpace.s4,
            0,
            StbSpace.s4,
            StbSpace.s4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                approve ? 'اعتماد الطلب' : 'رفض الطلب',
                style: textTheme.titleMedium,
              ),
              Text(
                '${subject.kind.label} ${subject.employeeName}',
                style: textTheme.bodyMedium,
              ),
              if (subject.capacity != null)
                Text(
                  'تقرر بصفتك ${capacityLabel(subject.capacity)}'
                  '${behalf == null ? '' : ' عن $behalf'}',
                  style: textTheme.bodySmall,
                ),
              if (approve && subject.takesSubstitute) ...[
                const SizedBox(height: StbSpace.s4),
                const StbFieldLabel('الموظف البديل'),
                _SubstituteRow(
                  choice: _substitute,
                  touched: _touchedSubstitute,
                  onTap: _pickSubstitute,
                ),
              ],
              if (!approve) ...[
                const SizedBox(height: StbSpace.s4),
                const StbFieldLabel('سبب الرفض (اختياري)'),
                Wrap(
                  spacing: StbSpace.s2,
                  runSpacing: StbSpace.s1,
                  children: [
                    for (final reason in RejectReason.values)
                      ChoiceChip(
                        label: Text(reason.label),
                        selected: _reason == reason,
                        showCheckmark: false,
                        selectedColor: colors.danger.withValues(alpha: 0.14),
                        onSelected: (selected) =>
                            setState(() => _reason = selected ? reason : null),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: StbSpace.s4),
              StbTextField(
                label: 'ملاحظة تظهر لصاحب الطلب (اختيارية)',
                controller: _notes,
                maxLines: 3,
              ),
              const SizedBox(height: StbSpace.s4),
              Row(
                children: [
                  Expanded(
                    child: StbButton(
                      label: 'إلغاء',
                      variant: StbButtonVariant.ghost,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: StbSpace.s3),
                  Expanded(
                    child: StbButton(
                      label: approve ? 'اعتماد' : 'رفض',
                      variant: approve
                          ? StbButtonVariant.primary
                          : StbButtonVariant.danger,
                      onPressed: _confirm,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubstituteRow extends StatelessWidget {
  const _SubstituteRow({
    required this.choice,
    required this.touched,
    required this.onTap,
  });

  final SubstituteChoice? choice;
  final bool touched;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final choice = this.choice;
    return StbCard(
      onTap: onTap,
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Row(
        children: [
          Icon(LucideIcons.userCog, size: 20, color: colors.accent),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Text(
              choice == null
                  ? (touched ? 'بلا بديل' : 'اختر من يقوم بعمله')
                  : '${choice.name} — ${choice.mode.label}',
            ),
          ),
          Icon(LucideIcons.chevronLeft, size: 18, color: colors.textMuted),
        ],
      ),
    );
  }
}
