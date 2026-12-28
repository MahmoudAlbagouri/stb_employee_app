import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/arabic_plural.dart';
import 'package:stb_core/format/bidi.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/state/resource_cubit.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../core/access/capabilities.dart';
import '../../files/presentation/file_opening.dart';
import '../domain/employee_file.dart';
import '../domain/employee_ref.dart';

class EmployeeFileCubit extends ResourceCubit<EmployeeFile> {
  EmployeeFileCubit(EmployeesRepository repository, String id)
    : super(() => repository.file(id));
}

/// ملف موظف للإدارة: بياناته واتصال به، وعقده وراتبه وإجازاته لمن يملك عرضها.
class EmployeeFilePage extends StatelessWidget {
  const EmployeeFilePage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => EmployeeFileCubit(getIt(), id)..load(),
    child: Scaffold(
      appBar: const StbPageBar(title: 'ملف الموظف'),
      body: ResourceView<EmployeeFileCubit, EmployeeFile>(
        builder: (context, file) {
          final can = context.watch<Capabilities>();
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              StbSpace.s4,
              StbSpace.s2,
              StbSpace.s4,
              StbSpace.s8,
            ),
            children: [
              for (final card in [
                _HeaderCard(file),
                _DetailsCard(file),
                if (can.seesContracts) _ContractCard(file.contract),
                if (can.seesSalaries) _SalaryCard(file.salary),
                if (can.approvesLeaves || can.seesLeaves) _LeavesCard(file),
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: StbSpace.s3),
                  child: card,
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard(this.file);

  final EmployeeFile file;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final contacts = [
      if (file.phone case final phone?)
        ('اتصال', LucideIcons.phone, Uri(scheme: 'tel', path: phone)),
      if (file.email case final email?)
        ('بريد', LucideIcons.mail, Uri(scheme: 'mailto', path: email)),
    ];
    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StbAvatar(name: file.name, imageUrl: file.photoUrl, size: 56),
              const SizedBox(width: StbSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(file.name, style: textTheme.titleMedium),
                    if (file.subtitle.isNotEmpty)
                      Text(file.subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
              StbBadge(
                label: file.status.label,
                tone: file.status == EmployeeStatus.active
                    ? StbTone.success
                    : StbTone.neutral,
              ),
            ],
          ),
          if (contacts.isNotEmpty) ...[
            const SizedBox(height: StbSpace.s4),
            Row(
              spacing: StbSpace.s3,
              children: [
                for (final (label, icon, uri) in contacts)
                  Expanded(
                    child: StbButton(
                      label: label,
                      icon: icon,
                      variant: StbButtonVariant.secondary,
                      onPressed: () => openExternal(context, uri),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailsCard extends StatelessWidget {
  const _DetailsCard(this.file);

  final EmployeeFile file;

  @override
  Widget build(BuildContext context) => _Section(
    title: 'البيانات',
    rows: [
      ('كود الموظف', file.code),
      ('الهاتف', file.phone == null ? null : ltrValue(file.phone!)),
      ('البريد', file.email),
      ('الفرع', file.branchName),
      ('المدير المباشر', file.managerName),
      ('الوردية', file.shiftName),
      ('الجنسية', file.nationalityLabel),
      ('رقم الهوية', file.nationalId),
    ],
    trailing: file.residencyExpiry == null
        ? null
        : InfoRow(
            label: 'انتهاء ${file.residencyLabel ?? 'الإقامة'}',
            value: context.fmt.day(file.residencyExpiry),
            valueColor: _dueColor(context, file.residencyExpiry!),
          ),
  );
}

class _ContractCard extends StatelessWidget {
  const _ContractCard(this.contract);

  final EmployeeContract? contract;

  @override
  Widget build(BuildContext context) {
    final contract = this.contract;
    final end = contract?.endDate;
    return _Section(
      title: 'العقد',
      emptyText: contract == null ? 'لا عقد مسجَّل له' : null,
      rows: [
        ('النوع', contract?.type),
        (
          'البداية',
          contract?.startDate == null
              ? null
              : context.fmt.day(contract!.startDate),
        ),
        (
          'الإجازة السنوية',
          contract?.annualLeaveDays == null
              ? null
              : daysLabel(contract!.annualLeaveDays!),
        ),
      ],
      trailing: end == null
          ? null
          : InfoRow(
              label: 'النهاية',
              value: context.fmt.day(end),
              valueColor: _dueColor(context, end),
            ),
    );
  }
}

class _SalaryCard extends StatelessWidget {
  const _SalaryCard(this.salary);

  final EmployeeSalary? salary;

  @override
  Widget build(BuildContext context) {
    final salary = this.salary;
    final fmt = context.fmt;
    return _Section(
      title: 'الراتب',
      emptyText: salary == null ? 'لا راتب مسجَّل له' : null,
      rows: [
        if (salary != null) ...[
          ('الأساسي', fmt.money(salary.basic)),
          ('البدلات', fmt.money(salary.allowances)),
        ],
      ],
      trailing: salary == null
          ? null
          : InfoRow(
              label: 'الإجمالي',
              value: fmt.money(salary.total),
              isEmphasized: true,
            ),
    );
  }
}

class _LeavesCard extends StatelessWidget {
  const _LeavesCard(this.file);

  static const _shown = 5;

  final EmployeeFile file;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    return _Section(
      title: 'آخر الإجازات',
      emptyText: file.leaves.isEmpty ? 'لا إجازات مسجَّلة' : null,
      rows: [
        for (final leave in file.leaves.take(_shown))
          (
            [
              leave.typeName,
              if (leave.status == 'pending') 'بانتظار القرار',
              if (leave.status == 'rejected') 'مرفوضة',
            ].join(' · '),
            '${fmt.shortDay(leave.startDate)} ← ${fmt.shortDay(leave.endDate)}',
          ),
      ],
    );
  }
}

/// مضى أحمر، وخلال 60 يوماً برتقالي (نافذة «محتاج متابعة»).
Color? _dueColor(BuildContext context, DateTime date) {
  final days = date.difference(context.fmt.today()).inDays;
  if (days < 0) return context.colors.danger;
  return days <= 60 ? context.colors.warning : null;
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.rows,
    this.trailing,
    this.emptyText,
  });

  final String title;

  /// السطر الفارغ لا يُعرض
  final List<(String, String?)> rows;
  final Widget? trailing;
  final String? emptyText;

  @override
  Widget build(BuildContext context) => StbCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(title),
        if (emptyText != null)
          Text(emptyText!, style: Theme.of(context).textTheme.bodySmall),
        for (final (label, value) in rows)
          if (value != null) InfoRow(label: label, value: value),
        ?trailing,
      ],
    ),
  );
}
