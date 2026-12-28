import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/details/detail_rows.dart';
import '../../../files/presentation/widgets/attachments_list.dart';
import '../../domain/request_detail.dart';
import '../../domain/request_item.dart';
import '../cubit/request_detail_cubit.dart';
import '../widgets/approval_timeline.dart';
import '../widgets/request_actions.dart';
import '../widgets/request_ui.dart';

/// طلب كامل: لصاحبه، ولمديره في الهيكل، ولصاحب الصلاحية. تفتحه القوائم
/// والإشعارات.
class RequestDetailPage extends StatelessWidget {
  const RequestDetailPage({required this.kind, required this.id, super.key});

  final RequestKind kind;
  final String id;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => RequestDetailCubit(getIt(), kind, id)..load(),
    child: Scaffold(
      appBar: StbPageBar(title: 'طلب ${kind.label}'),
      body: ResourceView<RequestDetailCubit, RequestDetail>(
        builder: (context, detail) => _DetailView(detail),
      ),
      bottomNavigationBar: const RequestActions(),
    ),
  );
}

class _DetailView extends StatelessWidget {
  const _DetailView(this.detail);

  final RequestDetail detail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final employee = detail.employee;
    final reason = detail.reason;
    final substitute = detail.substitute;

    return ListView(
      padding: const EdgeInsets.all(StbSpace.s4),
      children: staggered([
        StbCard(
          child: Row(
            children: [
              StbAvatar(name: employee.name, imageUrl: employee.photoUrl),
              const SizedBox(width: StbSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(employee.name, style: textTheme.titleSmall),
                    if (employee.subtitle.isNotEmpty)
                      Text(employee.subtitle, style: textTheme.bodySmall),
                    if (employee.managerName != null)
                      Text(
                        'مديره: ${employee.managerName}',
                        style: textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              StbBadge(label: detail.status.label, tone: detail.status.tone),
            ],
          ),
        ),
        const SizedBox(height: StbSpace.s4),
        StbCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionTitle('بيانات الطلب'),
              DetailRows(detail.fields),
              InfoRow(
                label: 'تاريخ الطلب',
                value: context.fmt.dateTime(detail.date),
              ),
              if (reason != null) ...[
                const Divider(height: StbSpace.s5),
                Text('السبب', style: textTheme.bodySmall),
                Text(reason, style: textTheme.bodyMedium),
              ],
            ],
          ),
        ),
        if (detail.attachments.isNotEmpty) ...[
          const SizedBox(height: StbSpace.s4),
          StbCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle('المرفقات (${detail.attachments.length})'),
                AttachmentsList(detail.attachments),
              ],
            ),
          ),
        ],
        if (substitute != null) ...[
          const SizedBox(height: StbSpace.s4),
          _SubstituteCard(substitute),
        ],
        const SizedBox(height: StbSpace.s4),
        StbCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionTitle('من وافق حسب الهيكل'),
              if (detail.steps.isEmpty)
                Text(
                  'قُدِّم هذا الطلب قبل تسجيل مسارات الاعتماد',
                  style: textTheme.bodySmall,
                )
              else
                ApprovalTimeline(detail.steps),
            ],
          ),
        ),
      ]),
    );
  }
}

class _SubstituteCard extends StatelessWidget {
  const _SubstituteCard(this.substitute);

  final RequestSubstitute substitute;

  @override
  Widget build(BuildContext context) {
    final permissions = substitute.permissions.values.toList();
    return StbCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('الموظف البديل'),
          InfoRow(
            label: substitute.name,
            value: substitute.mode.label,
            icon: LucideIcons.userCog,
          ),
          if (permissions.isNotEmpty)
            Wrap(
              spacing: StbSpace.s2,
              runSpacing: StbSpace.s1,
              children: [
                for (final label in permissions)
                  StbBadge(label: label, tone: StbTone.neutral),
              ],
            ),
        ],
      ),
    );
  }
}
