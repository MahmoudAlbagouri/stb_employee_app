import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/dashboard_overview.dart';
import 'dashboard_blocks.dart';
import 'dashboard_charts.dart';

/// المبيعات: الأرقام الكبرى، ثم الاتجاه والتوزيع والترتيب.
class SalesSection extends StatelessWidget {
  const SalesSection({required this.sales, super.key});

  final SalesOverview sales;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fmt = context.fmt;
    final margin = sales.marginPercent;
    final peakHour = _peakHour();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardHeading(
          title: 'المبيعات',
          icon: LucideIcons.chartNoAxesCombined,
        ),
        StbGrid(
          columns: 2,
          children: [
            KpiTile(
              label: 'إجمالي المبيعات',
              value: fmt.money(sales.total),
              icon: LucideIcons.banknote,
              color: colors.accent,
              change: changeOf(sales.total, sales.previousTotal),
            ),
            KpiTile(
              label: 'مجمل الربح',
              value: fmt.money(sales.grossProfit),
              icon: LucideIcons.trendingUp,
              color: colors.success,
              change: changeOf(sales.grossProfit, sales.previousGrossProfit),
              note: margin == null
                  ? null
                  : 'هامش ${margin.toStringAsFixed(1)}%',
            ),
            KpiTile(
              label: 'عدد الفواتير',
              value: '${sales.invoices}',
              icon: LucideIcons.receiptText,
              color: colors.info,
              change: changeOf(
                Decimal.fromInt(sales.invoices),
                Decimal.fromInt(sales.previousInvoices),
              ),
            ),
            KpiTile(
              label: 'على العملاء الآن',
              value: fmt.money(sales.receivables),
              icon: LucideIcons.hourglass,
              color: colors.warning,
              note: sales.returnsTotal == Decimal.zero
                  ? null
                  : 'مرتجعات ${fmt.money(sales.returnsTotal)}',
            ),
          ],
        ),
        if (sales.openShifts != null && sales.openShifts! > 0)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: StbBadge(
              label: '${sales.openShifts} وردية كاشير مفتوحة الآن',
              tone: StbTone.accent,
              pulse: true,
            ),
          ),
        if (sales.daily.isNotEmpty)
          ChartPanel(
            title: 'المبيعات اليومية',
            subtitle: 'الخط المتقطع: الفترة السابقة',
            child: TrendChart(
              days: [for (final day in sales.daily) day.date],
              values: [for (final day in sales.daily) day.total],
              previous: sales.previousDaily,
            ),
          ),
        if (sales.paymentMethods.isNotEmpty)
          ChartPanel(
            title: 'طرق الدفع',
            subtitle: 'المقبوض من العملاء في الفترة',
            child: DonutChart(
              slices: [
                for (final method in sales.paymentMethods)
                  DonutSlice(method.name, method.total),
              ],
              center: fmt.number(
                sales.paymentMethods.fold(
                  Decimal.zero,
                  (sum, m) => sum + m.total,
                ),
              ),
              centerLabel: fmt.currency.symbol,
            ),
          ),
        if (peakHour != null)
          ChartPanel(
            title: 'ساعات الذروة',
            subtitle: 'الأكثر مبيعاً: الساعة ${_hourLabel(peakHour)}',
            child: ColumnChart(
              labels: [for (var h = 0; h < 24; h++) _hourLabel(h)],
              values: sales.byHour,
              labelEvery: 6,
              tooltip: (h) => '${_hourLabel(h)}\n${fmt.money(sales.byHour[h])}',
            ),
          ),
        if (sales.byCategory.isNotEmpty)
          ChartPanel(
            title: 'المبيعات حسب التصنيف',
            child: DonutChart(
              slices: [
                for (final category in sales.byCategory.take(6))
                  DonutSlice(category.name, category.total),
              ],
              center: '${sales.byCategory.length}',
              centerLabel: 'تصنيف',
            ),
          ),
        ChartPanel(
          title: 'الأصناف الأكثر مبيعاً',
          child: RankedList(
            items: sales.topProducts,
            format: (item) => fmt.money(item.total),
          ),
        ),
        if (sales.branches.length > 1)
          ChartPanel(
            title: 'مقارنة الفروع',
            child: RankedList(
              items: sales.branches,
              limit: 10,
              format: (item) => fmt.money(item.total),
            ),
          ),
        if (sales.cashiers?.isNotEmpty ?? false)
          ChartPanel(
            title: 'أداء الكاشيرات',
            child: RankedList(
              items: sales.cashiers!,
              format: (item) => fmt.money(item.total),
            ),
          ),
        ChartPanel(
          title: 'أكبر العملاء',
          child: RankedList(
            items: sales.topCustomers,
            format: (item) => fmt.money(item.total),
          ),
        ),
        if (sales.topDebtors.isNotEmpty)
          ChartPanel(
            title: 'أكبر المديونيات',
            subtitle: 'مبالغ لم تُحصَّل حتى الآن',
            child: RankedList(
              items: sales.topDebtors,
              format: (item) => fmt.money(item.total),
            ),
          ),
      ],
    );
  }

  /// أعلى ساعة مبيعاً، أو null إن لم يُبع شيء
  int? _peakHour() {
    if (sales.byHour.every((value) => value == Decimal.zero)) return null;
    var peak = 0;
    for (var h = 1; h < sales.byHour.length; h++) {
      if (sales.byHour[h] > sales.byHour[peak]) peak = h;
    }
    return peak;
  }

  String _hourLabel(int hour) => '${hour.toString().padLeft(2, '0')}:00';
}
