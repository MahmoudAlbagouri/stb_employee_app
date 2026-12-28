import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/performance_review.dart';

/// معيار في التقييم: المقيّم يختار وصفاً (ممتاز… ضعيف) وله ملاحظة، ومن يقرأ
/// يرى الوصف المختار وملاحظته فقط.
class ReviewCriterionCard extends StatelessWidget {
  const ReviewCriterionCard({
    required this.criterion,
    this.score,
    this.comment,
    this.onScore,
    this.commentController,
    super.key,
  });

  final ReviewCriterion criterion;
  final int? score;

  /// ملاحظة المقيّم في القراءة
  final String? comment;

  /// `null` = قراءة فقط
  final ValueChanged<int>? onScore;
  final TextEditingController? commentController;

  bool get _editable => onScore != null;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(criterion.name, style: textTheme.labelLarge),
              ),
              Text('وزنه ${criterion.weight}٪', style: textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: StbSpace.s2),
          if (_editable) ...[
            Wrap(
              spacing: StbSpace.s2,
              runSpacing: StbSpace.s2,
              children: [
                for (final MapEntry(key: value, value: label)
                    in scoreLevels.entries)
                  ChoiceChip(
                    label: Text(label),
                    selected: score == value,
                    showCheckmark: false,
                    onSelected: (_) => onScore!(value),
                    selectedColor: colors.accent.withValues(alpha: 0.14),
                    backgroundColor: colors.surface2,
                    side: BorderSide(
                      color: score == value ? colors.accent : colors.border,
                    ),
                    labelStyle: textTheme.labelMedium?.copyWith(
                      color: score == value
                          ? colors.accent
                          : colors.textSecondary,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: StbSpace.s3),
            StbTextField(
              label: 'ملاحظة على هذا المعيار (اختيارية)',
              controller: commentController,
              maxLines: 2,
              inputFormatters: [LengthLimitingTextInputFormatter(500)],
            ),
          ] else ...[
            Text(
              scoreLevels[score] ?? 'لم يُقيَّم',
              style: textTheme.labelLarge?.copyWith(color: colors.accent),
            ),
            if (comment case final text? when text.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: StbSpace.s1),
                child: Text(text, style: textTheme.bodySmall),
              ),
          ],
        ],
      ),
    );
  }
}
