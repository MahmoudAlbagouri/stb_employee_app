import 'package:equatable/equatable.dart';

import '../../../core/details/detail_field.dart';
import '../../files/domain/app_file.dart';

enum NotificationSeverity { info, success, warning, danger }

/// إشعار في صندوق المستخدم.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.severity,
    required this.details,
    required this.createdAt,
    required this.requiresAck,
    this.readAt,
    this.acknowledgedAt,
    this.senderName,
    this.link,
    this.attachments = const [],
  });

  final String id;
  final String title;
  final String body;
  final NotificationSeverity severity;
  final List<DetailField> details;
  final DateTime createdAt;
  final bool requiresAck;
  final DateTime? readAt;
  final DateTime? acknowledgedAt;
  final String? senderName;

  /// صفحة الويب التي يفتحها؛ التطبيق يحوّلها لمساره
  final String? link;

  /// مرفقات رسالة الإدارة. في البث اللحظي بلا روابط: تُطلب عند الفتح
  final List<AppFile> attachments;

  bool get hasUnresolvedFiles => attachments.any((file) => file.url == null);

  bool get isRead => readAt != null;
  bool get needsAck => requiresAck && acknowledgedAt == null;

  AppNotification copyWith({DateTime? readAt, DateTime? acknowledgedAt}) =>
      AppNotification(
        id: id,
        title: title,
        body: body,
        severity: severity,
        details: details,
        createdAt: createdAt,
        requiresAck: requiresAck,
        senderName: senderName,
        link: link,
        attachments: attachments,
        readAt: readAt ?? this.readAt,
        acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      );

  @override
  List<Object?> get props => [id, readAt, acknowledgedAt];
}

class NotificationsPage {
  const NotificationsPage({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.unread,
  });

  final List<AppNotification> items;
  final int page;
  final int totalPages;
  final int unread;
}

/// ما يصل من البث اللحظي.
sealed class NotificationEvent {
  const NotificationEvent();
}

final class NotificationReceived extends NotificationEvent {
  const NotificationReceived(this.notification);

  final AppNotification notification;
}

/// قرأ المستخدم أو أخفى من جهاز آخر.
final class NotificationsSynced extends NotificationEvent {
  const NotificationsSynced({this.unread});

  final int? unread;
}
