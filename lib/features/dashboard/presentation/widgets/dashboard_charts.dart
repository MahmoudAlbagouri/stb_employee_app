import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';

// الرسوم تحتاج `double` لمواضع النقاط فقط: المبلغ يبقى Decimal، ويُعرض في
// التلميح بتنسيق عملة الشركة.
double _plot(Decimal value) => value.toDouble();

/// ألوان الفئات بالترتيب: ألوان الهوية ثم الدلالية.
List<Color> seriesColors(BuildContext context) {
  final c = context.colors;
  return [c.accent, c.primaryLight, c.success, c.warning, c.info, c.danger];
}

TextStyle? _axis(BuildContext context) =>
    Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 10);

/// خط المبيعات يوماً بيوم، وتحته الفترة السابقة متقطعة للمقارنة.
class TrendChart extends StatelessWidget {
  const TrendChart({
    required this.days,
    required this.values,
    this.previous = const [],
    super.key,
  });

  final List<DateTime> days;
  final List<Decimal> values;
  final List<Decimal> previous;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fmt = context.fmt;
    List<FlSpot> spots(List<Decimal> list) => [
      for (var i = 0; i < list.length; i++)
        FlSpot(i.toDouble(), _plot(list[i])),
    ];
    final step = math.max(1, (days.length / 4).ceil());

    return SizedBox(
      height: 190,
      child: LineChart(
        LineChartData(
          minY: 0,
          gridData: FlGridData(
            drawVerticalLine: false,
            getDrawingHorizontalLine: (_) => FlLine(
              color: colors.border.withValues(alpha: 0.5),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            topTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i % step != 0 || i >= days.length) {
                    return const SizedBox.shrink();
                  }
                  final day = days[i];
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      '${day.day}/${day.month}',
                      style: _axis(context),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => colors.surface3,
              fitInsideHorizontally: true,
              getTooltipItems: (spots) => [
                for (final spot in spots)
                  spot.barIndex == 0 && spot.spotIndex < days.length
                      ? LineTooltipItem(
                          '${fmt.shortDay(days[spot.spotIndex])}\n'
                          '${fmt.money(values[spot.spotIndex])}',
                          Theme.of(context).textTheme.labelMedium!,
                        )
                      : null,
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots(values),
              isCurved: true,
              preventCurveOverShooting: true,
              color: colors.accent,
              barWidth: 2.5,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    colors.accent.withValues(alpha: 0.28),
                    colors.accent.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
            if (previous.isNotEmpty)
              LineChartBarData(
                spots: spots(previous),
                isCurved: true,
                preventCurveOverShooting: true,
                color: colors.textMuted,
                barWidth: 1.5,
                dashArray: const [4, 4],
                dotData: const FlDotData(show: false),
              ),
          ],
        ),
        duration: StbMotion.slow,
      ),
    );
  }
}

/// أعمدة متجاورة بعناوين قصيرة تحتها، والأعلى بلون أبرز.
class ColumnChart extends StatelessWidget {
  const ColumnChart({
    required this.labels,
    required this.values,
    this.labelEvery = 1,
    this.tooltip,
    this.height = 160,
    super.key,
  });

  final List<String> labels;
  final List<Decimal> values;

  /// عنوان كل كم عمود (24 ساعة لا تتسع عناوينها كلها)
  final int labelEvery;
  final String Function(int index)? tooltip;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final peak = values.isEmpty
        ? -1
        : values.indexOf(values.reduce((a, b) => a > b ? a : b));
    final width = math.max(
      4.0,
      math.min(22.0, 220 / math.max(1, values.length)),
    );

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            topTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final i = value.toInt();
                  if (i % labelEvery != 0 || i >= labels.length) {
                    return const SizedBox.shrink();
                  }
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(labels[i], style: _axis(context)),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            enabled: tooltip != null,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => colors.surface3,
              fitInsideHorizontally: true,
              getTooltipItem: (group, _, _, _) => BarTooltipItem(
                tooltip!(group.x),
                Theme.of(context).textTheme.labelMedium!,
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < values.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: _plot(values[i]),
                    width: width,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(StbRadius.sm),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: i == peak
                          ? [colors.accent, colors.accentGlow]
                          : [colors.primary, colors.primaryLight],
                    ),
                  ),
                ],
              ),
          ],
        ),
        duration: StbMotion.slow,
      ),
    );
  }
}

/// شريحة دائرية بقيمتها واسمها في المفتاح.
class DonutSlice {
  const DonutSlice(this.label, this.value, {this.color});

  final String label;
  final Decimal value;
  final Color? color;
}

/// حلقة النسب ومفتاحها بجانبها، وفي وسطها رقم.
class DonutChart extends StatelessWidget {
  const DonutChart({
    required this.slices,
    required this.center,
    required this.centerLabel,
    super.key,
  });

  final List<DonutSlice> slices;
  final String center;
  final String centerLabel;

  @override
  Widget build(BuildContext context) {
    final palette = seriesColors(context);
    final textTheme = Theme.of(context).textTheme;
    final total = slices.fold(Decimal.zero, (sum, s) => sum + s.value);
    Color colorOf(int i) => slices[i].color ?? palette[i % palette.length];

    return Row(
      children: [
        SizedBox.square(
          dimension: 132,
          child: Stack(
            alignment: Alignment.center,
            children: [
              PieChart(
                PieChartData(
                  sectionsSpace: 2,
                  centerSpaceRadius: 44,
                  startDegreeOffset: -90,
                  sections: [
                    for (var i = 0; i < slices.length; i++)
                      PieChartSectionData(
                        value: _plot(slices[i].value),
                        color: colorOf(i),
                        radius: 18,
                        showTitle: false,
                      ),
                  ],
                ),
                duration: StbMotion.slow,
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(center, style: textTheme.titleSmall),
                  Text(centerLabel, style: textTheme.labelSmall),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: StbSpace.s4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < slices.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: colorOf(i),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: StbSpace.s2),
                      Expanded(
                        child: Text(
                          slices[i].label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall,
                        ),
                      ),
                      Text(
                        total == Decimal.zero
                            ? '—'
                            : '${(_plot(slices[i].value) / _plot(total) * 100).round()}%',
                        style: textTheme.labelMedium,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
