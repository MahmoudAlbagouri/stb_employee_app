import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/request_rules.dart';
import 'eligibility_gate.dart';

/// ما يحق اقتراضه: سقف نهاية الخدمة (حيث يراكمها قانون الدولة) وحد الخصم الشهري.
class LoanLimitsCard extends StatelessWidget {
  const LoanLimitsCard({required this.limits, super.key});

  final LoanLimits limits;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final colors = context.colors;
    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('ما يحق اقتراضه'),
          if (limits.enforced) ...[
            InfoRow(
              label: 'مكافأة نهاية الخدمة اليوم',
              value: fmt.money(limits.eosAccrued),
            ),
            if (limits.outstanding > Decimal.zero)
              InfoRow(
                label: 'قروض قائمة ومعلّقة',
                value: fmt.money(limits.outstanding),
              ),
            InfoRow(
              label: 'المتاح لقرض جديد',
              value: fmt.money(limits.available),
              valueColor: colors.accent,
              isEmphasized: true,
            ),
            const Divider(height: StbSpace.s5),
          ],
          InfoRow(
            label: 'أقصى خصم شهري (${limits.debtPercent}% من الراتب)',
            value: fmt.money(limits.monthlyCap),
          ),
          InfoRow(
            label: 'المتبقي منه لقسط جديد',
            value: fmt.money(limits.monthlyRoom),
            valueColor: limits.monthlyRoom > Decimal.zero
                ? colors.success
                : colors.danger,
          ),
          if (limits.minAmount > Decimal.zero)
            InfoRow(label: 'أقل قرض', value: fmt.money(limits.minAmount)),
        ],
      ),
    );
  }
}

/// القسط المتوقع، وتنبيه إن تجاوز الحد مع عدد الأقساط الذي يتسع له الراتب.
class LoanInstallmentHint extends StatelessWidget {
  const LoanInstallmentHint({
    required this.amount,
    required this.monthly,
    required this.limits,
    required this.onSuggestion,
    super.key,
  });

  final Decimal? amount;
  final Decimal? monthly;
  final LoanLimits? limits;
  final ValueChanged<int> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final amount = this.amount;
    final monthly = this.monthly;
    final limits = this.limits;
    final exceedsEos =
        limits != null &&
        limits.enforced &&
        amount != null &&
        amount > limits.available;
    final exceedsRoom =
        limits != null && monthly != null && monthly > limits.monthlyRoom;
    final suggested = exceedsRoom && amount != null
        ? limits.installmentsFor(amount)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (monthly != null) ...[
          const SizedBox(height: StbSpace.s2),
          Text(
            'القسط الشهري: ${fmt.money(monthly)}',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: exceedsRoom
                  ? context.colors.danger
                  : context.colors.accent,
            ),
          ),
        ],
        if (exceedsRoom) ...[
          const SizedBox(height: StbSpace.s2),
          NoticeCard(
            icon: LucideIcons.triangleAlert,
            tone: StbTone.warning,
            text: suggested == null
                ? 'لا يتسع الراتب لأقساط جديدة الآن'
                : 'القسط أعلى من المتبقي للخصم شهرياً — اجعلها $suggested '
                      'قسطاً على الأقل',
          ),
          if (suggested != null)
            TextButton(
              onPressed: () => onSuggestion(suggested),
              child: Text('اجعلها $suggested قسطاً'),
            ),
        ],
        if (exceedsEos) ...[
          const SizedBox(height: StbSpace.s2),
          const NoticeCard(
            icon: LucideIcons.triangleAlert,
            tone: StbTone.warning,
            text: 'المبلغ أعلى من المتاح بمكافأة نهاية الخدمة',
          ),
        ],
      ],
    );
  }
}
