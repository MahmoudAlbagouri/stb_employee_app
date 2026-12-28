import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_colors.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../employees/domain/employee_ref.dart';
import '../../domain/request_item.dart';
import '../cubit/requests_list_cubit.dart';
import 'request_ui.dart';

/// أنواع الطلبات المتاحة لهذا المستخدم.
List<RequestKind> availableRequestKinds(Capabilities capabilities) => [
  if (capabilities.canRequestLeave) RequestKind.leave,
  if (capabilities.canRequestAdvance) RequestKind.advance,
  if (capabilities.canRequestLoan) RequestKind.loan,
  if (capabilities.canResign) RequestKind.resignation,
];

/// ما يسجّله من الإدارة عن موظف.
List<RequestKind> registerableRequestKinds(Capabilities capabilities) => [
  if (capabilities.registersLeaves) RequestKind.leave,
  if (capabilities.registersAdvances) RequestKind.advance,
  if (capabilities.registersLoans) RequestKind.loan,
];

/// يفتح نموذج الطلب، ويحدّث القائمة إن أُرسل الطلب. [employee]: من يُسجَّل عنه.
/// يعيد `true` إن أُرسل.
Future<bool> openRequestForm(
  BuildContext context,
  RequestKind kind, {
  EmployeeRef? employee,
}) async {
  final route = kind.newRoute;
  if (route == null) return false;
  final cubit = context.read<MyRequestsCubit>();
  final created = await context.push<bool>(route, extra: employee) ?? false;
  if (created) await cubit.refresh();
  return created;
}

/// قائمة "طلب جديد" السفلية.
Future<bool> showNewRequestSheet(
  BuildContext context,
  List<RequestKind> kinds, {
  EmployeeRef? employee,
}) async {
  final kind = await showModalBottomSheet<RequestKind>(
    context: context,
    useRootNavigator: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          StbSpace.s4,
          0,
          StbSpace.s4,
          StbSpace.s4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              employee == null ? 'طلب جديد' : 'طلب عن ${employee.name}',
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            const SizedBox(height: StbSpace.s3),
            for (final kind in kinds)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: StbIconTile(
                  icon: kind.icon,
                  color: kind.color(sheetContext),
                ),
                title: Text(
                  'طلب ${kind.label}',
                  style: Theme.of(sheetContext).textTheme.labelLarge,
                ),
                trailing: Icon(
                  LucideIcons.chevronLeft,
                  size: 18,
                  color: sheetContext.colors.textMuted,
                ),
                onTap: () => Navigator.pop(sheetContext, kind),
              ),
          ],
        ),
      ),
    ),
  );
  if (kind == null || !context.mounted) return false;
  return openRequestForm(context, kind, employee: employee);
}
