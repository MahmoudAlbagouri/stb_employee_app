import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../core/routing/app_routes.dart';
import '../domain/employee_ref.dart';
import 'employee_picker.dart';

/// دليل الموظفين النشطين: بحث بالاسم أو الكود أو الجوال، ثم فتح الملف.
class EmployeesPage extends StatefulWidget {
  const EmployeesPage({super.key});

  @override
  State<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends State<EmployeesPage> {
  var _query = '';

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => EmployeesCubit(getIt())..load(),
    child: Scaffold(
      appBar: const StbPageBar(title: 'الموظفون', subtitle: 'النشطون وملفاتهم'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              StbSpace.s4,
              StbSpace.s2,
              StbSpace.s4,
              StbSpace.s2,
            ),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: const InputDecoration(
                hintText: 'ابحث بالاسم أو الكود أو الجوال',
                prefixIcon: Icon(LucideIcons.search, size: 18),
              ),
            ),
          ),
          Expanded(
            child: ResourceView<EmployeesCubit, List<EmployeeRef>>(
              isEmpty: (employees) => employees.isEmpty,
              empty: const EmptyView(
                title: 'لا موظفين نشطين',
                icon: LucideIcons.users,
              ),
              builder: (context, employees) => _list(
                employees
                    .where((employee) => employee.matches(_query))
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _list(List<EmployeeRef> employees) {
    if (employees.isEmpty) {
      return const EmptyView(
        title: 'لا موظف بهذا البحث',
        icon: LucideIcons.userSearch,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        StbSpace.s4,
        0,
        StbSpace.s4,
        StbSpace.s8,
      ),
      itemCount: employees.length,
      separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s2),
      itemBuilder: (context, index) => _EmployeeTile(employees[index]),
    );
  }
}

class _EmployeeTile extends StatelessWidget {
  const _EmployeeTile(this.employee);

  final EmployeeRef employee;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return StbCard(
      onTap: () => context.push(AppRoutes.employeeFile(employee.id)),
      padding: const EdgeInsets.all(StbSpace.s3),
      child: Row(
        children: [
          StbAvatar(name: employee.name, imageUrl: employee.photoUrl, size: 40),
          const SizedBox(width: StbSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(employee.name, style: textTheme.labelLarge),
                Text(
                  [
                    ?employee.code,
                    if (employee.subtitle.isNotEmpty) employee.subtitle,
                  ].join(' · '),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Icon(LucideIcons.chevronLeft, size: 18),
        ],
      ),
    );
  }
}
