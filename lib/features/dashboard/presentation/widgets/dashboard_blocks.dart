import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/dashboard_overview.dart';

/// التغير عن الفترة السابقة بالنسبة المئوية؛ null إن لم يكن قبلها شيء.
double? changeOf(Decimal current, Decimal previous) => previous == Decimal.zero
    ? null
    : ((current - previous) / previous).toDouble() * 100;

/// رقم بارز، وتحته تغيّره عن الفترة السابقة إن وُجد.
class KpiTile extends StatelessWidget {
  const KpiTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.change,
    this.note,
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  /// % عن الفترة السابقة
  final double? change;

  /// سطر صغير بدل التغير (هامش الربح مثلاً)
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final change = this.change;
    final up = (change ?? 0) >= 0;

    return StbCard(
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StbIconTile(icon: icon, color: color, size: 32),
              const Spacer(),
              if (change != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      up ? LucideIcons.trendingUp : LucideIcons.trendingDown,
                      size: 14,
                      color: up ? colors.success : colors.danger,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '${change.abs().toStringAsFixed(change.abs() < 10 ? 1 : 0)}%',
                      style: textTheme.labelSmall?.copyWith(
                        color: up ? colors.success : colors.danger,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: StbSpace.s2),
          SizedBox(
            height: 26,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(value, style: textTheme.titleMedium),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall,
          ),
          if (note != null)
            Text(note!, style: textTheme.labelSmall?.copyWith(color: color)),
        ],
      ),
    );
  }
}

/// كارت رسم أو قائمة: عنوان، وسطر يشرح ما يُقاس، ثم المحتوى.
class ChartPanel extends StatelessWidget {
  const ChartPanel({
    required this.title,
    required this.child,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: StbSpace.s3),
      child: StbCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: textTheme.titleSmall),
            if (subtitle != null) Text(subtitle!, style: textTheme.bodySmall),
            const SizedBox(height: StbSpace.s3),
            child,
          ],
        ),
      ),
    );
  }
}

/// ترتيب بأشرطة نسبية للأكبر: الأصناف، العملاء، الفروع...
class RankedList extends StatelessWidget {
  const RankedList({
    required this.items,
    required this.format,
    this.limit = 5,
    super.key,
  });

  final List<NamedAmount> items;
  final String Function(NamedAmount item) format;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    if (items.isEmpty) {
      return Text('لا شيء في هذه الفترة', style: textTheme.bodySmall);
    }
    final shown = items.take(limit).toList();
    final top = shown.map((item) => item.total).reduce((a, b) => a > b ? a : b);

    return Column(
      children: [
        for (final (index, item) in shown.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: StbSpace.s1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodyMedium,
                      ),
                    ),
                    const SizedBox(width: StbSpace.s2),
                    Text(format(item), style: textTheme.labelLarge),
                  ],
                ),
                const SizedBox(height: StbSpace.s1),
                TweenAnimationBuilder<double>(
                  tween: Tween(
                    begin: 0,
                    end: top == Decimal.zero
                        ? 0
                        : (item.total / top).toDouble(),
                  ),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : StbMotion.slow + StbMotion.stagger * index,
                  curve: StbMotion.emphasized,
                  builder: (_, value, _) => ClipRRect(
                    borderRadius: BorderRadius.circular(StbRadius.sm),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 5,
                      backgroundColor: colors.surface3,
                      valueColor: AlwaysStoppedAnimation(
                        index == 0 ? colors.accent : colors.primaryLight,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// عنوان قسم من اللوحة بأيقونته.
class DashboardHeading extends StatelessWidget {
  const DashboardHeading({required this.title, required this.icon, super.key});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: StbSpace.s6, bottom: StbSpace.s3),
    child: Row(
      children: [
        Icon(icon, size: 18, color: context.colors.accent),
        const SizedBox(width: StbSpace.s2),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}
