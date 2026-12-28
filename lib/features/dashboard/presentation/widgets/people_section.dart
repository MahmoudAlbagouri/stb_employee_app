import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/dashboard_overview.dart';
import 'dashboard_blocks.dart';
import 'dashboard_charts.dart';

/// الموارد البشرية والحضور: من حضر اليوم، وما ينتظر قراراً أو متابعة.
class PeopleSection extends StatelessWidget {
  const PeopleSection({this.hr, this.attendance, super.key});

  final HrOverview? hr;
  final AttendanceToday? attendance;

  static const _pendingLabels = {
    'leaves': 'إجازات',
    'advances': 'سلف',
    'loans': 'قروض',
    'bonuses': 'مكافآت',
    'deductions': 'خصومات',
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fmt = context.fmt;
    final hr = this.hr;
    final attendance = this.attendance;
    final payroll = hr?.payroll;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DashboardHeading(
          title: 'الموظفون والحضور',
          icon: LucideIcons.users,
        ),
        if (hr != null)
          StbGrid(
            columns: 2,
            children: [
              KpiTile(
                label: 'موظف نشط',
                value: '${hr.active}',
                icon: LucideIcons.userCheck,
                color: colors.success,
                note: hr.newHires == 0 ? null : '${hr.newHires} انضموا حديثاً',
              ),
              KpiTile(
                label: 'طلبات بانتظار القرار',
                value: '${hr.pendingTotal}',
                icon: LucideIcons.clipboardList,
                color: colors.warning,
              ),
              KpiTile(
                label: 'عقود تنتهي خلال 30 يوماً',
                value: '${hr.contractsEnding}',
                icon: LucideIcons.fileClock,
                color: colors.danger,
              ),
              KpiTile(
                label: 'وثائق تنتهي خلال 30 يوماً',
                value: '${hr.residencyExpiring}',
                icon: LucideIcons.idCard,
                color: colors.info,
              ),
            ],
          ),
        if (attendance != null && attendance.total > 0)
          ChartPanel(
            title: 'حضور اليوم',
            child: DonutChart(
              slices: [
                DonutSlice(
                  'في الموعد',
                  Decimal.fromInt(attendance.present),
                  color: colors.success,
                ),
                DonutSlice(
                  'متأخر',
                  Decimal.fromInt(attendance.late),
                  color: colors.warning,
                ),
                DonutSlice(
                  'في إجازة',
                  Decimal.fromInt(attendance.onLeave),
                  color: colors.info,
                ),
                DonutSlice(
                  'غائب',
                  Decimal.fromInt(attendance.absent),
                  color: colors.danger,
                ),
              ],
              center: '${attendance.present + attendance.late}',
              centerLabel: 'من ${attendance.total}',
            ),
          ),
        if (hr != null && hr.pendingTotal > 0)
          ChartPanel(
            title: 'بانتظار الموافقة',
            subtitle: 'طلبات لم يُبتّ فيها',
            child: RankedList(
              items: [
                for (final entry in hr.pending.entries)
                  if (entry.value > 0)
                    NamedAmount(
                      _pendingLabels[entry.key] ?? entry.key,
                      Decimal.fromInt(entry.value),
                    ),
              ],
              format: (item) => '${item.total}',
            ),
          ),
        if (hr != null && hr.departments.isNotEmpty)
          ChartPanel(
            title: 'الموظفون حسب القسم',
            child: DonutChart(
              slices: [
                for (final department in hr.departments.take(6))
                  DonutSlice(department.name, department.total),
              ],
              center: '${hr.active}',
              centerLabel: 'موظف',
            ),
          ),
        if (hr != null && hr.branches.length > 1)
          ChartPanel(
            title: 'الموظفون حسب الفرع',
            child: RankedList(
              items: hr.branches,
              limit: 10,
              format: (item) => '${item.total}',
            ),
          ),
        if (payroll != null && payroll.isNotEmpty)
          ChartPanel(
            title: 'مسيرات الرواتب',
            subtitle: 'صافي آخر المسيرات',
            child: ColumnChart(
              labels: [
                for (final run in payroll) '${run.month}/${run.year % 100}',
              ],
              values: [for (final run in payroll) run.total],
              tooltip: (i) =>
                  '${fmt.month(payroll[i].month, payroll[i].year)}\n'
                  '${fmt.money(payroll[i].total)}'
                  '${payroll[i].paid ? '' : '\nلم يُصرف بعد'}',
            ),
          ),
      ],
    );
  }
}
