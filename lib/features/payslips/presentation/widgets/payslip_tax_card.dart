import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/payslip.dart';

/// ضريبة الشهر خطوة بخطوة: ما يخضع، وضريبته في السنة، وما خُصم قبلها.
class PayslipTaxCard extends StatelessWidget {
  const PayslipTaxCard({required this.tax, super.key});

  final PayslipTax tax;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final colors = context.colors;
    final isRefund = tax.tax < Decimal.zero;
    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(tax.name),
          InfoRow(label: 'خاضع بعد التأمينات', value: fmt.money(tax.base)),
          if (tax.isExempt)
            const _Note('أنت معفى من ضريبة الرواتب.')
          else if (tax.isFlat)
            const _Note('جهة عمل غير أصلية: نسبة واحدة بلا إعفاء ولا شرائح.')
          else ...[
            InfoRow(label: 'إعفاؤك السنوي', value: fmt.money(tax.exemption)),
            InfoRow(
              label: 'خاضع في السنة بهذا المعدل',
              value: fmt.money(tax.annualNet),
            ),
            InfoRow(label: 'ضريبته السنوية', value: fmt.money(tax.annualTax)),
            if (!tax.isFirstMonth) ...[
              InfoRow(
                label: 'المستحق من أول السنة',
                value: fmt.money(tax.dueToDate),
              ),
              InfoRow(
                label: 'خُصم قبل هذا الشهر',
                value: fmt.money(tax.withheldBefore),
              ),
            ],
          ],
          const Divider(height: StbSpace.s5),
          InfoRow(
            label: isRefund ? 'رُدّ إليك هذا الشهر' : 'ضريبة هذا الشهر',
            value: fmt.money(tax.tax.abs()),
            valueColor: isRefund ? colors.success : null,
            isEmphasized: true,
          ),
          if (tax.carried > Decimal.zero)
            _Note(
              'خُصم منك ${fmt.money(tax.carried)} زيادة قبل هذا الشهر، '
              'تُستنفد من الأشهر التالية وما بقي يُرد في ديسمبر.',
            ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: StbSpace.s2),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: context.colors.textMuted),
    ),
  );
}
