import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:stb_core/theme/stb_tokens.dart';
import 'package:stb_core/widgets/widgets.dart';

import '../../../../core/access/capabilities.dart';
import '../../../../core/routing/app_routes.dart';
import '../bloc/notifications_bloc.dart';
import '../widgets/notification_filters.dart';
import '../widgets/notification_tile.dart';

enum _Action { hideRead, settings }

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  Future<void> _run(BuildContext context, _Action action) async {
    switch (action) {
      case _Action.settings:
        await context.push(AppRoutes.notificationSettings);
      case _Action.hideRead:
        final bloc = context.read<NotificationsBloc>();
        final confirmed = await showConfirmSheet(
          context,
          title: 'إخفاء المقروء',
          message: 'تُخفى كل الإشعارات المقروءة من قائمتك. غير المقروء يبقى.',
          confirmLabel: 'إخفاء',
        );
        if (confirmed) bloc.add(const NotificationsReadHidden());
    }
  }

  @override
  Widget build(BuildContext context) {
    final canHide = context.select(
      (Capabilities capabilities) => capabilities.hidesNotifications,
    );
    return BlocBuilder<NotificationsBloc, NotificationsState>(
      builder: (context, state) {
        final bloc = context.read<NotificationsBloc>();
        return Scaffold(
          appBar: StbPageBar(
            title: 'الإشعارات',
            subtitle: state.unread > 0 ? '${state.unread} غير مقروء' : null,
            actions: [
              if (state.unread > 0)
                IconButton(
                  tooltip: 'تعليم الكل كمقروء',
                  onPressed: () => bloc.add(const NotificationsAllRead()),
                  icon: const Icon(LucideIcons.checkCheck, size: 20),
                ),
              PopupMenuButton<_Action>(
                tooltip: 'المزيد',
                icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
                onSelected: (action) => _run(context, action),
                itemBuilder: (_) => [
                  if (canHide)
                    const PopupMenuItem(
                      value: _Action.hideRead,
                      child: Text('إخفاء المقروء'),
                    ),
                  const PopupMenuItem(
                    value: _Action.settings,
                    child: Text('ما يصلني'),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              const NotificationFilters(),
              Expanded(child: _body(context, state, bloc, canHide)),
            ],
          ),
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    NotificationsState state,
    NotificationsBloc bloc,
    bool canHide,
  ) {
    if (!state.isLoaded) return const LoadingSkeleton();

    final failure = state.failure;
    if (state.items.isEmpty && failure != null) {
      return ErrorView(
        failure: failure,
        onRetry: () => bloc.add(const NotificationsRefreshed()),
      );
    }

    Future<void> refresh() {
      final done = Completer<void>();
      bloc.add(NotificationsRefreshed(done: done));
      return done.future;
    }

    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: refresh,
        child: const EmptyView(
          title: 'لا توجد إشعارات',
          icon: LucideIcons.bell,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: refresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (scroll) {
          if (scroll.metrics.extentAfter < 200) {
            bloc.add(const NotificationsMoreRequested());
          }
          return false;
        },
        child: ListView.separated(
          padding: const EdgeInsets.all(StbSpace.s4),
          itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: StbSpace.s2),
          itemBuilder: (context, index) {
            if (index >= state.items.length) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(StbSpace.s3),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            final item = state.items[index];
            final tile = entrance(index, NotificationTile(item: item));
            if (!canHide) {
              return KeyedSubtree(key: ValueKey(item.id), child: tile);
            }
            return Dismissible(
              key: ValueKey(item.id),
              onDismissed: (_) => bloc.add(NotificationHidden(item)),
              background: const _HideBackground(),
              child: tile,
            );
          },
        ),
      ),
    );
  }
}

class _HideBackground extends StatelessWidget {
  const _HideBackground();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: StbSpace.s4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Icon(LucideIcons.eyeOff, size: 20),
        Icon(LucideIcons.eyeOff, size: 20),
      ],
    ),
  );
}
