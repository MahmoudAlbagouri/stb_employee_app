part of 'notifications_bloc.dart';

sealed class NotificationsEvent {
  const NotificationsEvent();
}

final class NotificationsStarted extends NotificationsEvent {
  const NotificationsStarted();
}

final class NotificationsRefreshed extends NotificationsEvent {
  const NotificationsRefreshed({this.done});

  /// يكتمل بانتهاء التحديث، ولو لم تتغير الحالة (سحب التحديث ينتظره).
  final Completer<void>? done;
}

final class NotificationsMoreRequested extends NotificationsEvent {
  const NotificationsMoreRequested();
}

/// التطبيق ذهب للخلفية.
final class NotificationsPaused extends NotificationsEvent {
  const NotificationsPaused();
}

/// التطبيق عاد للواجهة.
final class NotificationsResumed extends NotificationsEvent {
  const NotificationsResumed();
}

final class NotificationOpened extends NotificationsEvent {
  const NotificationOpened(this.notification);

  final AppNotification notification;
}

final class NotificationAcknowledged extends NotificationsEvent {
  const NotificationAcknowledged(this.notification);

  final AppNotification notification;
}

/// يخفي إشعاراً من قائمته.
final class NotificationHidden extends NotificationsEvent {
  const NotificationHidden(this.notification);

  final AppNotification notification;
}

final class NotificationsReadHidden extends NotificationsEvent {
  const NotificationsReadHidden();
}

/// يعرض مجموعة واحدة، أو غير المقروء وحده.
final class NotificationsFiltered extends NotificationsEvent {
  const NotificationsFiltered({this.group, this.unreadOnly = false});

  final String? group;
  final bool unreadOnly;
}

final class NotificationsAllRead extends NotificationsEvent {
  const NotificationsAllRead();
}

final class _StreamEventArrived extends NotificationsEvent {
  const _StreamEventArrived(this.event);

  final NotificationEvent event;
}
