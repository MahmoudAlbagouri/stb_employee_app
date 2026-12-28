import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/request_detail.dart';

/// من وافق حسب الهيكل: خطوة تحت خطوة، ومن قرر وبأي صفة ومتى.
class ApprovalTimeline extends StatelessWidget {
  const ApprovalTimeline(this.steps, {super.key});

  final List<ApprovalStep> steps;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (index, step) in steps.indexed)
        _Step(step: step, isLast: index == steps.length - 1),
    ],
  );
}

class _Step extends StatelessWidget {
  const _Step({required this.step, required this.isLast});

  final ApprovalStep step;
  final bool isLast;

  (IconData, StbTone) get _look => switch (step.status) {
    ApprovalStepStatus.done => (LucideIcons.send, StbTone.accent),
    ApprovalStepStatus.pending => (LucideIcons.clock, StbTone.warning),
    ApprovalStepStatus.approved => (LucideIcons.check, StbTone.success),
    ApprovalStepStatus.rejected => (LucideIcons.x, StbTone.danger),
    ApprovalStepStatus.skipped => (LucideIcons.minus, StbTone.neutral),
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final (icon, tone) = _look;
    final color = tone.resolve(context);
    final approver = step.approverName;
    final decider = step.decidedByName;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.12),
                ),
                child: Icon(icon, size: 14, color: color),
              ),
              if (!isLast)
                Expanded(child: Container(width: 1, color: colors.border)),
            ],
          ),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : StbSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(step.title, style: textTheme.labelLarge),
                      ),
                      Text(
                        step.status.label,
                        style: textTheme.labelSmall?.copyWith(color: color),
                      ),
                    ],
                  ),
                  Text(step.who, style: textTheme.bodySmall),
                  if (step.kind == 'manager' &&
                      decider != null &&
                      approver != null &&
                      approver != decider)
                    Text(
                      'كان منتظَراً من $approver',
                      style: textTheme.bodySmall,
                    ),
                  if (step.reason != null)
                    Text(
                      'السبب: ${step.reason!.label}',
                      style: textTheme.bodySmall,
                    ),
                  if (step.notes != null)
                    Text(
                      '«${step.notes}»',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  if (step.decidedAt != null)
                    Text(
                      context.fmt.dateTime(step.decidedAt),
                      style: textTheme.labelSmall,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
