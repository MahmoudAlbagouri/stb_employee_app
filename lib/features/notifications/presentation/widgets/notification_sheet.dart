import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/di/service_locator.dart';
import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/format/company_format.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../../core/details/detail_rows.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../files/presentation/widgets/attachments_list.dart';
import '../../domain/app_notification.dart';
import '../../domain/notifications_repository.dart';
import '../bloc/notifications_bloc.dart';
import '../notification_route.dart';

extension NotificationSeverityUi on NotificationSeverity {
  StbTone get tone => switch (this) {
    NotificationSeverity.info => StbTone.accent,
    NotificationSeverity.success => StbTone.success,
    NotificationSeverity.warning => StbTone.warning,
    NotificationSeverity.danger => StbTone.danger,
  };
}

const _tabs = {
  AppRoutes.home,
  AppRoutes.attendance,
  AppRoutes.requests,
  AppRoutes.manage,
  AppRoutes.profile,
};

/// تفاصيل الإشعار. القراءة تُسجَّل عند فتحه، و«فتح» يذهب لسجله نفسه.
Future<void> showNotificationSheet(
  BuildContext context,
  AppNotification notification,
) async {
  final bloc = context.read<NotificationsBloc>()
    ..add(NotificationOpened(notification));
  final route = routeOfLink(notification.link, context.read<Capabilities>());
  final router = GoRouter.of(context);

  final open = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.55,
      maxChildSize: 0.9,
      builder: (_, controller) => _Sheet(
        notification: notification,
        controller: controller,
        canOpen: route != null,
        onAcknowledge: () => bloc.add(NotificationAcknowledged(notification)),
      ),
    ),
  );
  if (open != true || route == null) return;
  // التبويب يُنتقل إليه، والصفحة تُفتح فوق الإشعارات
  if (_tabs.contains(route)) {
    router.go(route);
  } else {
    unawaited(router.push(route));
  }
}

class _Sheet extends StatefulWidget {
  const _Sheet({
    required this.notification,
    required this.controller,
    required this.canOpen,
    required this.onAcknowledge,
  });

  final AppNotification notification;
  final ScrollController controller;
  final bool canOpen;
  final VoidCallback onAcknowledge;

  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  late AppNotification _item = widget.notification;

  @override
  void initState() {
    super.initState();
    if (_item.hasUnresolvedFiles) unawaited(_resolveFiles());
  }

  /// وصل بالبث اللحظي بلا روابط مرفقاته
  Future<void> _resolveFiles() async {
    try {
      final fresh = await getIt<NotificationsRepository>().detail(_item.id);
      if (mounted) setState(() => _item = fresh);
    } on AppFailure {
      // يبقى بلا روابط: الضغط على المرفق يقول له يحدّث
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ListView(
      controller: widget.controller,
      padding: EdgeInsetsDirectional.fromSTEB(
        StbSpace.s4,
        0,
        StbSpace.s4,
        StbSpace.s6 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Text(_item.title, style: textTheme.titleMedium),
        const SizedBox(height: StbSpace.s1),
        Text(
          [
            context.fmt.dateTime(_item.createdAt),
            ?_item.senderName,
          ].join(' · '),
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: StbSpace.s3),
        Text(_item.body, style: textTheme.bodyMedium),
        if (_item.details.isNotEmpty) ...[
          const Divider(height: StbSpace.s6),
          DetailRows(_item.details),
        ],
        if (_item.attachments.isNotEmpty) ...[
          const Divider(height: StbSpace.s6),
          SectionTitle('المرفقات (${_item.attachments.length})'),
          AttachmentsList(_item.attachments),
        ],
        if (widget.canOpen) ...[
          const SizedBox(height: StbSpace.s4),
          StbButton(
            label: 'فتح',
            icon: LucideIcons.squareArrowOutUpRight,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
        if (_item.needsAck) ...[
          const SizedBox(height: StbSpace.s3),
          StbButton(
            label: 'تم الاطلاع',
            icon: LucideIcons.check,
            variant: widget.canOpen
                ? StbButtonVariant.secondary
                : StbButtonVariant.primary,
            onPressed: () {
              widget.onAcknowledge();
              Navigator.pop(context);
            },
          ),
        ],
      ],
    );
  }
}
