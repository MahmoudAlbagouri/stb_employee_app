import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:stb_core/format/bidi.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/payslip.dart';

/// تأمينات الشهر بفروعها ونسبها، وما تدفعه المنشأة عنه فوق راتبه.
class PayslipInsuranceCard extends StatelessWidget {
  const PayslipInsuranceCard({required this.detail, super.key});

  final PayslipDetail detail;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(detail.insuranceName),
          for (final line in detail.insuranceLines) ...[
            Text(line.name, style: textTheme.labelLarge),
            Text(
              'عليك ${ltrValue('${line.employeeRate}%')} وعلى المنشأة '
              '${ltrValue('${line.employerRate}%')} من ${fmt.money(line.base)}',
              style: textTheme.bodySmall,
            ),
            if (line.employee > Decimal.zero)
              InfoRow(label: 'خُصم منك', value: fmt.money(line.employee)),
            const SizedBox(height: StbSpace.s2),
          ],
          if (detail.insuranceEmployer > Decimal.zero)
            InfoRow(
              label: 'دفعته المنشأة عنك',
              value: fmt.money(detail.insuranceEmployer),
              valueColor: context.colors.success,
              isEmphasized: true,
            ),
        ],
      ),
    );
  }
}
