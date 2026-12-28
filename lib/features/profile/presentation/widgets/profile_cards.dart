import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/arabic_plural.dart';
import 'package:stb_core/format/bidi.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../domain/employee_profile.dart';

class ProfileHeaderCard extends StatelessWidget {
  const ProfileHeaderCard({required this.profile, super.key});

  final EmployeeProfile profile;

  bool _expiresSoon(BuildContext context, DateTime date) =>
      date.difference(context.fmt.today()).inDays < 30;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = [?profile.jobTitle, ?profile.departmentName].join(' · ');

    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StbAvatar(
                name: profile.displayName,
                imageUrl: profile.photoUrl,
                size: 64,
                ring: true,
              ),
              const SizedBox(width: StbSpace.s4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.displayName, style: textTheme.titleMedium),
                    if (subtitle.isNotEmpty)
                      Text(subtitle, style: textTheme.bodySmall),
                    if (profile.roleName != null) ...[
                      const SizedBox(height: StbSpace.s1),
                      StbBadge(label: profile.roleName!, tone: StbTone.accent),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: StbSpace.s6),
          InfoRow(
            label: 'البريد',
            value: profile.email,
            icon: LucideIcons.mail,
          ),
          if (profile.employeeCode != null)
            InfoRow(
              label: 'كود الموظف',
              value: profile.employeeCode!,
              icon: LucideIcons.hash,
            ),
          if (profile.phone != null)
            InfoRow(
              label: 'الهاتف',
              value: ltrValue(profile.phone!),
              icon: LucideIcons.phone,
            ),
          if (profile.managerName != null)
            InfoRow(
              label: 'المدير المباشر',
              value: profile.managerName!,
              icon: LucideIcons.userRound,
            ),
          if (profile.branchName != null)
            InfoRow(
              label: 'الفرع',
              value: profile.branchName!,
              icon: LucideIcons.building2,
            ),
          if (profile.nationalityLabel != null)
            InfoRow(
              label: 'الجنسية',
              value: profile.nationalityLabel!,
              icon: LucideIcons.flag,
            ),
          if (profile.residencyExpiry != null)
            InfoRow(
              label: 'انتهاء ${profile.residencyLabel ?? 'الإقامة'}',
              value: context.fmt.day(profile.residencyExpiry),
              icon: LucideIcons.idCard,
              valueColor: _expiresSoon(context, profile.residencyExpiry!)
                  ? context.colors.warning
                  : null,
            ),
          if (profile.joinDate != null)
            InfoRow(
              label: 'تاريخ التعيين',
              value: context.fmt.day(profile.joinDate),
              icon: LucideIcons.calendar,
            ),
        ],
      ),
    );
  }
}

/// رصيد الإجازات بحلقة النسبة.
class LeaveBalanceCard extends StatelessWidget {
  const LeaveBalanceCard({required this.balance, super.key});

  final LeaveBalance balance;

  String _days(double value) => value == value.roundToDouble()
      ? '${value.toInt()}'
      : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle('رصيد الإجازات (${balance.year})'),
          Row(
            children: [
              ProgressRing(
                progress: balance.remainingShare,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    balance.remaining == balance.remaining.roundToDouble()
                        ? CountUp(
                            balance.remaining.toInt(),
                            style: textTheme.titleLarge,
                          )
                        : Text(
                            _days(balance.remaining),
                            style: textTheme.titleLarge,
                          ),
                    Text('متبقٍ', style: textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: StbSpace.s5),
              Expanded(
                child: Column(
                  children: [
                    InfoRow(
                      label: 'الرصيد الكلي',
                      value: _days(balance.totalAllowance),
                    ),
                    InfoRow(
                      label: 'المستهلك',
                      value: _days(balance.consumedDays),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SalaryCard extends StatelessWidget {
  const SalaryCard({required this.profile, super.key});

  final EmployeeProfile profile;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fmt = context.fmt;
    final salary = profile.salary!;
    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('الراتب والمديونية'),
          InfoRow(
            label: 'إجمالي الراتب',
            value: fmt.money(salary.total),
            valueColor: colors.accent,
            isEmphasized: true,
          ),
          InfoRow(label: 'الأساسي', value: fmt.money(salary.basic)),
          InfoRow(label: 'البدلات', value: fmt.money(salary.allowances)),
          const Divider(height: StbSpace.s5),
          InfoRow(
            label: 'إجمالي المديونية',
            value: fmt.money(profile.totalDebt),
            valueColor: colors.danger,
          ),
          InfoRow(
            label: 'نسبة المديونية للراتب',
            value: '${profile.debtToSalaryRatio}%',
          ),
        ],
      ),
    );
  }
}

class ContractCard extends StatelessWidget {
  const ContractCard({required this.contract, super.key});

  final ContractInfo contract;

  @override
  Widget build(BuildContext context) {
    final days = contract.daysUntilExpiry;
    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            'حالة العقد',
            action: StbBadge(
              label: contract.statusLabel,
              tone: contract.isExpiringSoon ? StbTone.warning : StbTone.success,
            ),
          ),
          if (contract.endDate != null)
            InfoRow(
              label: 'تاريخ الانتهاء',
              value: context.fmt.day(contract.endDate),
            ),
          if (days != null && days >= 0)
            InfoRow(label: 'المتبقي', value: daysLabel(days)),
        ],
      ),
    );
  }
}
