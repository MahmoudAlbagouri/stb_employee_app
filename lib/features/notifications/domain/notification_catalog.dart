import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

class NotificationTypeInfo extends Equatable {
  const NotificationTypeInfo({
    required this.key,
    required this.label,
    required this.group,
    required this.mutable,
  });

  final String key;
  final String label;
  final String group;

  /// رسائل الإدارة مثلاً لا تُكتم
  final bool mutable;

  @override
  List<Object?> get props => [key, label, group, mutable];
}

/// أنواع الإشعارات ومجموعاتها: مصدرها السيرفر، فنوع جديد يظهر بلا تحديث.
class NotificationCatalog extends Equatable {
  const NotificationCatalog({required this.groups, required this.types});

  factory NotificationCatalog.fromJson(JsonMap json) => NotificationCatalog(
    groups: {
      for (final row in json.mapList('groups'))
        row.str('key'): row.str('label'),
    },
    types: [
      for (final row in json.mapList('types'))
        NotificationTypeInfo(
          key: row.str('key'),
          label: row.str('label'),
          group: row.str('group'),
          mutable: row['mutable'] != false,
        ),
    ],
  );

  /// المفتاح ← الاسم
  final Map<String, String> groups;
  final List<NotificationTypeInfo> types;

  List<NotificationTypeInfo> mutableIn(String group) => [
    for (final type in types)
      if (type.group == group && type.mutable) type,
  ];

  @override
  List<Object?> get props => [groups, types];
}
