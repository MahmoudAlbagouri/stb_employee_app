import 'package:flutter/material.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/employee_profile.dart';

/// «مكافآتي»: كل مكافأة بتاريخها ومبلغها وهل صُرفت، الأحدث أولاً.
class BonusesCard extends StatefulWidget {
  const BonusesCard({required this.bonuses, super.key});

  final ProfileBonuses bonuses;

  @override
  State<BonusesCard> createState() => _BonusesCardState();
}

class _BonusesCardState extends State<BonusesCard> {
  static const _preview = 5;

  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final all = widget.bonuses.items;
    final shown = _expanded ? all : all.take(_preview);
    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            'مكافآتي',
            action: all.isEmpty
                ? null
                : Text(
                    context.fmt.money(widget.bonuses.total),
                    style: textTheme.titleSmall?.copyWith(
                      color: context.colors.accent,
                    ),
                  ),
          ),
          if (all.isEmpty)
            Text('لا مكافآت مسجلة لك بعد.', style: textTheme.bodySmall),
          for (final bonus in shown) _BonusRow(bonus: bonus),
          if (all.length > _preview)
            TextButton(
              onPressed: () => setState(() => _expanded = !_expanded),
              child: Text(
                _expanded ? 'عرض الأحدث فقط' : 'عرض الكل (${all.length})',
              ),
            ),
        ],
      ),
    );
  }
}

class _BonusRow extends StatelessWidget {
  const _BonusRow({required this.bonus});

  final ProfileBonus bonus;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: StbSpace.s2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(bonus.notes ?? 'مكافأة', style: textTheme.labelLarge),
                if (bonus.payoutDate != null)
                  Text(
                    context.fmt.day(bonus.payoutDate),
                    style: textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: StbSpace.s3),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                context.fmt.money(bonus.amount),
                style: textTheme.labelLarge,
              ),
              const SizedBox(height: StbSpace.s1),
              StbBadge(
                label: bonus.isPaid ? 'صُرفت' : 'لم تُصرف بعد',
                tone: bonus.isPaid ? StbTone.success : StbTone.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
