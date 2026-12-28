import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/format/bidi.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../attendance/presentation/widgets/attendance_status_ui.dart';
import '../../../employees/domain/employee_ref.dart';
import '../../../files/presentation/file_opening.dart';
import '../../../requests/presentation/widgets/new_request.dart';
import '../../domain/org_node.dart';

/// بطاقة موظف من الهيكل: بياناته وحالته، والاتصال به، وتسجيل طلب عنه لمن له ذلك.
Future<void> showOrgNodeSheet(
  BuildContext context,
  OrgTree tree,
  OrgNode node,
) async {
  final kinds = registerableRequestKinds(context.read<Capabilities>());
  final register = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        _NodeSheet(tree: tree, node: node, canRegister: kinds.isNotEmpty),
  );
  if (register != true || !context.mounted) return;
  await showNewRequestSheet(
    context,
    kinds,
    employee: EmployeeRef(
      id: node.id,
      name: node.name,
      code: node.code,
      jobTitle: node.jobTitle,
      departmentName: node.departmentName,
      photoUrl: node.photoUrl,
    ),
  );
}

class _NodeSheet extends StatelessWidget {
  const _NodeSheet({
    required this.tree,
    required this.node,
    required this.canRegister,
  });

  final OrgTree tree;
  final OrgNode node;
  final bool canRegister;

  @override
  Widget build(BuildContext context) {
    final fmt = context.fmt;
    final textTheme = Theme.of(context).textTheme;
    final status = node.attendance;
    final manager = node.managerId == null ? null : tree.find(node.managerId!);
    final under = tree.sizeUnder(node.id);
    final phone = node.phone;
    final email = node.email;

    return SafeArea(
      child: SingleChildScrollView(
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
            Row(
              children: [
                StbAvatar(name: node.name, imageUrl: node.photoUrl, size: 56),
                const SizedBox(width: StbSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(node.name, style: textTheme.titleMedium),
                      if (node.subtitle.isNotEmpty)
                        Text(node.subtitle, style: textTheme.bodySmall),
                    ],
                  ),
                ),
                ?status?.badge(isToday: true),
              ],
            ),
            const Divider(height: StbSpace.s6),
            if (node.code != null)
              InfoRow(label: 'كود الموظف', value: node.code!),
            if (manager != null) InfoRow(label: 'مديره', value: manager.name),
            if (under > 0) InfoRow(label: 'من تحته', value: '$under موظف'),
            if (node.branchName != null)
              InfoRow(label: 'الفرع', value: node.branchName!),
            if (node.shiftName != null)
              InfoRow(label: 'الوردية', value: node.shiftName!),
            if (node.hireDate != null)
              InfoRow(label: 'الالتحاق', value: fmt.day(node.hireDate)),
            if (node.checkIn != null)
              InfoRow(label: 'حضر اليوم', value: fmt.time(node.checkIn)),
            if (node.lateMinutes > 0)
              InfoRow(label: 'تأخّر', value: formatMinutes(node.lateMinutes)),
            if (node.leaveStart != null)
              InfoRow(
                label: node.onLeaveNow ? 'في إجازة' : 'إجازة قادمة',
                value:
                    '${fmt.shortDay(node.leaveStart)} ← '
                    '${fmt.shortDay(node.leaveEnd)}',
              ),
            if (node.substituteName != null)
              InfoRow(label: 'بديله', value: node.substituteName!),
            if (phone != null) InfoRow(label: 'الهاتف', value: ltrValue(phone)),
            if (email != null) InfoRow(label: 'البريد', value: email),
            const SizedBox(height: StbSpace.s4),
            if (phone != null || email != null)
              Row(
                children: [
                  if (phone != null)
                    Expanded(
                      child: StbButton(
                        label: 'اتصال',
                        icon: LucideIcons.phone,
                        variant: StbButtonVariant.secondary,
                        onPressed: () => openExternal(
                          context,
                          Uri(scheme: 'tel', path: phone),
                        ),
                      ),
                    ),
                  if (phone != null && email != null)
                    const SizedBox(width: StbSpace.s3),
                  if (email != null)
                    Expanded(
                      child: StbButton(
                        label: 'بريد',
                        icon: LucideIcons.mail,
                        variant: StbButtonVariant.secondary,
                        onPressed: () => openExternal(
                          context,
                          Uri(scheme: 'mailto', path: email),
                        ),
                      ),
                    ),
                ],
              ),
            if (canRegister) ...[
              const SizedBox(height: StbSpace.s3),
              StbButton(
                label: 'تسجيل طلب عنه',
                icon: LucideIcons.clipboardPlus,
                onPressed: () => Navigator.pop(context, true),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
