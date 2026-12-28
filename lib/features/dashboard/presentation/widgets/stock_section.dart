import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/dashboard_overview.dart';
import 'dashboard_blocks.dart';

/// المشتريات والمخزون: ما على الشركة للموردين، وما يحتاج إعادة طلب.
class StockSection extends StatelessWidget {
  const StockSection({this.purchasing, this.inventory, super.key});

  final PurchasingOverview? purchasing;
  final InventoryOverview? inventory;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fmt = context.fmt;
    final purchasing = this.purchasing;
    final inventory = this.inventory;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardHeading(
          title: 'المشتريات والمخزون',
          icon: LucideIcons.package,
        ),
        StbGrid(
          columns: 2,
          children: [
            if (purchasing != null) ...[
              KpiTile(
                label: 'مشتريات الفترة',
                value: fmt.money(purchasing.total),
                icon: LucideIcons.shoppingCart,
                color: colors.primaryLight,
                change: changeOf(purchasing.total, purchasing.previousTotal),
              ),
              KpiTile(
                label: 'المستحق للموردين',
                value: fmt.money(purchasing.payables),
                icon: LucideIcons.wallet,
                color: colors.danger,
              ),
            ],
            if (inventory != null) ...[
              KpiTile(
                label: 'قيمة المخزون',
                value: fmt.money(inventory.value),
                icon: LucideIcons.warehouse,
                color: colors.accent,
              ),
              KpiTile(
                label: 'أصناف عند حدها أو تحته',
                value: '${inventory.low}',
                icon: LucideIcons.triangleAlert,
                color: colors.warning,
                note: inventory.negative == 0
                    ? null
                    : '${inventory.negative} برصيد سالب',
              ),
            ],
          ],
        ),
        if (inventory != null && inventory.lowStock.isNotEmpty)
          ChartPanel(
            title: 'أصناف تحتاج إعادة طلب',
            subtitle: 'الأبعد عن حدها الأدنى أولاً',
            child: Column(
              children: [
                for (final item in inventory.lowStock.take(6))
                  _LowStockRow(item: item),
              ],
            ),
          ),
        if (purchasing != null && purchasing.topSuppliers.isNotEmpty)
          ChartPanel(
            title: 'أكبر الموردين',
            subtitle: 'مشتريات الفترة',
            child: RankedList(
              items: purchasing.topSuppliers,
              format: (item) => fmt.money(item.total),
            ),
          ),
      ],
    );
  }
}

class _LowStockRow extends StatelessWidget {
  const _LowStockRow({required this.item});

  final LowStockItem item;

  String _qty(num value) =>
      value == value.roundToDouble() ? '${value.toInt()}' : '$value';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final negative = item.quantity < 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: StbSpace.s1),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyMedium,
                ),
                Text(item.warehouse, style: textTheme.bodySmall),
              ],
            ),
          ),
          Text(
            '${_qty(item.quantity)} / ${_qty(item.minQuantity)}',
            style: textTheme.labelLarge?.copyWith(
              color: negative ? colors.danger : colors.warning,
            ),
          ),
        ],
      ),
    );
  }
}
