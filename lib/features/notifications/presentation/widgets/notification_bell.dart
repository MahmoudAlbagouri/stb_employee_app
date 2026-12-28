import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/routing/app_routes.dart';
import '../bloc/notifications_bloc.dart';

/// جرس الإشعارات بعدّاد غير المقروء، يرن حين يصل إشعار جديد.
class NotificationBell extends StatefulWidget {
  const NotificationBell({this.color, super.key});

  final Color? color;

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell>
    with SingleTickerProviderStateMixin {
  static const _maxSwing = 0.32;

  late final AnimationController _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  void _onUnreadChanged(BuildContext context, NotificationsState state) {
    if (!MediaQuery.disableAnimationsOf(context)) _ring.forward(from: 0);
  }

  @override
  void dispose() {
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NotificationsBloc, NotificationsState>(
      listenWhen: (previous, current) => current.unread > previous.unread,
      listener: _onUnreadChanged,
      buildWhen: (previous, current) => previous.unread != current.unread,
      builder: (context, state) {
        final unread = state.unread;
        return IconButton(
          tooltip: 'الإشعارات',
          onPressed: () => context.push(AppRoutes.notifications),
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text(unread > 99 ? '99+' : '$unread'),
            child: AnimatedBuilder(
              animation: _ring,
              builder: (_, child) => Transform.rotate(
                angle: _swing(_ring.value),
                alignment: Alignment.topCenter,
                child: child,
              ),
              child: Icon(LucideIcons.bell, size: 22, color: widget.color),
            ),
          ),
        );
      },
    );
  }

  /// تأرجح يخفت، من مفصل الجرس أعلاه.
  double _swing(double progress) =>
      math.sin(progress * math.pi * 6) * _maxSwing * (1 - progress);
}
