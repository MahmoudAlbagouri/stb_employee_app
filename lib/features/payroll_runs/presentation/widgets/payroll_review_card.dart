import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/arabic_plural.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_state.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/payroll_review.dart';
import '../cubit/payroll_runs_cubits.dart';

/// «مراجعة قبل الصرف» في المسودة. تعذُّرها لا يحجب المسير ولا صرفه.
class PayrollReviewCard extends StatelessWidget {
  const PayrollReviewCard({super.key});

  @override
  Widget build(BuildContext context) => StbCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('مراجعة قبل الصرف'),
        BlocBuilder<PayrollReviewCubit, ResourceState<PayrollReview>>(
          builder: (context, state) => switch (state) {
            ResourceLoading() => const Padding(
              padding: EdgeInsets.all(StbSpace.s4),
              child: Center(child: CircularProgressIndicator()),
            ),
            ResourceFailed() => Row(
              children: [
                const Expanded(child: Text('تعذر تحميل المراجعة')),
                TextButton(
                  onPressed: context.read<PayrollReviewCubit>().load,
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
            ResourceLoaded(:final data) => _Review(review: data),
          },
        ),
      ],
    ),
  );
}

class _Review extends StatelessWidget {
  const _Review({required this.review});

  final PayrollReview review;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    final difference = review.difference;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(switch (difference) {
          null => 'لا مسير سابق للمقارنة',
          final d when d == Decimal.zero => 'نفس صافي الشهر السابق',
          final d when d > Decimal.zero =>
            'يزيد ${fmt.money(d)} عن الشهر السابق',
          final d => 'يقل ${fmt.money(-d)} عن الشهر السابق',
        }, style: textTheme.labelLarge),
        if (review.issues.isNotEmpty)
          _Expandable(
            title: 'يحتاج نظرك (${review.issues.length})',
            rows: [
              for (final issue in review.issues)
                _Line(
                  icon: LucideIcons.triangleAlert,
                  color: switch (issue.severity) {
                    IssueSeverity.danger => colors.danger,
                    IssueSeverity.warning => colors.warning,
                    IssueSeverity.info => colors.textMuted,
                  },
                  title: issue.name,
                  subtitle: issue.detail,
                ),
            ],
          ),
        if (review.changes.isNotEmpty)
          _Expandable(
            title: 'تغيّر عن الشهر السابق (${review.changes.length})',
            rows: [
              for (final change in review.changes)
                _Line(
                  icon: switch (change.kind) {
                    PayrollChangeKind.up => LucideIcons.trendingUp,
                    PayrollChangeKind.down => LucideIcons.trendingDown,
                    PayrollChangeKind.joined => LucideIcons.userPlus,
                    PayrollChangeKind.left => LucideIcons.userMinus,
                  },
                  color: change.difference < Decimal.zero
                      ? colors.danger
                      : colors.success,
                  title: change.name,
                  subtitle: switch (change.kind) {
                    PayrollChangeKind.joined => 'لم يكن في مسير الشهر السابق',
                    PayrollChangeKind.left => 'كان في الشهر السابق وليس في هذا',
                    _ => change.reasons.join('، '),
                  },
                  trailing: fmt.money(change.difference.abs()),
                ),
            ],
          ),
        if (review.outside.isNotEmpty)
          _Expandable(
            title: 'خارج مسيرات الشهر (${review.outside.length})',
            rows: [
              for (final name in review.outside)
                _Line(
                  icon: LucideIcons.userRound,
                  color: colors.textMuted,
                  title: name,
                ),
            ],
          ),
        if (review.pendingRequests > 0)
          _Line(
            icon: LucideIcons.clock,
            color: colors.warning,
            title: '${requestsLabel(review.pendingRequests)} بلا قرار',
            subtitle: 'ما يُعتمد بعد الصرف لا يدخل هذا المسير',
          ),
        if (review.issues.isEmpty && review.pendingRequests == 0)
          _Line(
            icon: LucideIcons.circleCheck,
            color: colors.success,
            title: 'لا شيء يحتاج نظرك قبل الصرف',
          ),
      ],
    );
  }
}

/// أول ثلاثة، والباقي بضغطة: مسير مئات الموظفين لا يطيل الصفحة.
class _Expandable extends StatefulWidget {
  const _Expandable({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  State<_Expandable> createState() => _ExpandableState();
}

class _ExpandableState extends State<_Expandable> {
  static const _preview = 3;

  var _expanded = false;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: StbSpace.s4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.title, style: Theme.of(context).textTheme.titleSmall),
        ..._expanded ? widget.rows : widget.rows.take(_preview),
        if (widget.rows.length > _preview)
          TextButton(
            onPressed: () => setState(() => _expanded = !_expanded),
            child: Text(_expanded ? 'عرض أقل' : 'عرض الكل'),
          ),
      ],
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: StbSpace.s2),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: StbSpace.s2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.labelLarge),
                if (subtitle?.isNotEmpty ?? false)
                  Text(subtitle!, style: textTheme.bodySmall),
              ],
            ),
          ),
          if (trailing != null)
            Text(
              trailing!,
              style: textTheme.labelMedium?.copyWith(color: color),
            ),
        ],
      ),
    );
  }
}
