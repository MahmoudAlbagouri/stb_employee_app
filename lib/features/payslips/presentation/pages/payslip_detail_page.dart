import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/arabic_plural.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/payslip.dart';
import '../../domain/payslips_repository.dart';
import '../widgets/payslip_insurance_card.dart';
import '../widgets/payslip_share_button.dart';
import '../widgets/payslip_tax_card.dart';

class PayslipDetailCubit extends ResourceCubit<PayslipDetail> {
  PayslipDetailCubit(PayslipsRepository repository, String id)
    : super(() => repository.detail(id));
}

class PayslipDetailPage extends StatelessWidget {
  const PayslipDetailPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => PayslipDetailCubit(getIt(), id)..load(),
    child: Scaffold(
      appBar: StbPageBar(
        title: 'قسيمة الراتب',
        actions: [PayslipShareButton(id: id)],
      ),
      body: ResourceView<PayslipDetailCubit, PayslipDetail>(
        builder: (context, detail) => _PayslipView(detail: detail),
      ),
    ),
  );
}

class _PayslipView extends StatelessWidget {
  const _PayslipView({required this.detail});

  final PayslipDetail detail;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final fmt = context.fmt;
    final summary = detail.summary;
    final notes = detail.notes;

    return ListView(
      padding: const EdgeInsets.all(StbSpace.s4),
      children: staggered([
        StbCard(
          gradient: colors.gradientPrimary,
          padding: const EdgeInsets.all(StbSpace.s5),
          child: Column(
            children: [
              Text(
                fmt.month(summary.month, summary.year),
                style: textTheme.labelLarge?.copyWith(color: Colors.white70),
              ),
              const SizedBox(height: StbSpace.s1),
              CountUpMoney(
                summary.netSalary,
                style: textTheme.headlineMedium?.copyWith(color: Colors.white),
              ),
              Text(
                'صافي الراتب',
                style: textTheme.bodySmall?.copyWith(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: StbSpace.s4),
        _LinesCard(
          title: 'المستحقات',
          lines: detail.earnings,
          totalLabel: 'إجمالي المستحقات',
          total: fmt.money(detail.totalEarnings),
          totalColor: colors.success,
        ),
        if (detail.deductions.isNotEmpty) ...[
          const SizedBox(height: StbSpace.s4),
          _LinesCard(
            title: 'الخصومات',
            lines: detail.deductions,
            totalLabel: 'إجمالي الخصومات',
            total: fmt.money(detail.totalDeductions),
            totalColor: colors.danger,
          ),
        ],
        if (detail.insuranceLines.isNotEmpty ||
            detail.insuranceEmployer > Decimal.zero) ...[
          const SizedBox(height: StbSpace.s4),
          PayslipInsuranceCard(detail: detail),
        ],
        if (detail.incomeTax case final tax?) ...[
          const SizedBox(height: StbSpace.s4),
          PayslipTaxCard(tax: tax),
        ],
        if (detail.absenceDays > 0 ||
            detail.lateMinutes > 0 ||
            detail.overtimeMinutes > 0) ...[
          const SizedBox(height: StbSpace.s4),
          StbCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle('من الحضور'),
                InfoRow(
                  label: 'أيام الغياب',
                  value: daysLabel(detail.absenceDays),
                ),
                InfoRow(
                  label: 'دقائق التأخير',
                  value: '${detail.lateMinutes} دقيقة',
                ),
                InfoRow(
                  label: 'دقائق الإضافي',
                  value: '${detail.overtimeMinutes} دقيقة',
                ),
              ],
            ),
          ),
        ],
        if (notes != null) ...[
          const SizedBox(height: StbSpace.s4),
          StbCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionTitle('ملاحظات'),
                Text(notes, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ]),
    );
  }
}

class _LinesCard extends StatelessWidget {
  const _LinesCard({
    required this.title,
    required this.lines,
    required this.totalLabel,
    required this.total,
    required this.totalColor,
  });

  final String title;
  final List<PayslipLine> lines;
  final String totalLabel;
  final String total;
  final Color totalColor;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(title),
          for (final line in lines)
            InfoRow(label: line.label, value: fmt.money(line.amount)),
          const Divider(height: StbSpace.s5),
          InfoRow(
            label: totalLabel,
            value: total,
            valueColor: totalColor,
            isEmphasized: true,
          ),
        ],
      ),
    );
  }
}
