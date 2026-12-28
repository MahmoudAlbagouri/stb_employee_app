import 'package:stb_core/utils/json.dart';

import '../../../core/details/detail_field.dart';
import '../../files/domain/app_file.dart';
import '../domain/app_notification.dart';

AppNotification notificationFromJson(JsonMap json) => AppNotification(
  id: json.str('id'),
  title: json.str('title'),
  body: json.str('body'),
  severity: _severity(json.strOrNull('severity')),
  details: json.mapList('details').map(DetailField.fromJson).toList(),
  createdAt: json.instant('createdAt') ?? DateTime.now().toUtc(),
  requiresAck: json.flag('requiresAck'),
  readAt: json.instant('readAt'),
  acknowledgedAt: json.instant('acknowledgedAt'),
  senderName: json.mapOrNull('sender')?.strOrNull('name'),
  link: json.strOrNull('link'),
  attachments: json.mapList('attachments').map(AppFile.fromJson).toList(),
);

NotificationSeverity _severity(String? value) => switch (value) {
  'success' => NotificationSeverity.success,
  'warning' => NotificationSeverity.warning,
  'danger' => NotificationSeverity.danger,
  _ => NotificationSeverity.info,
};
