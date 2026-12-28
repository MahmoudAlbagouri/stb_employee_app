import 'app_notification.dart';
import 'notification_catalog.dart';

abstract interface class NotificationsRepository {
  /// [group]: مجموعة الأنواع؛ [unreadOnly]: غير المقروء وحده.
  Future<NotificationsPage> inbox({
    int page = 1,
    String? group,
    bool unreadOnly = false,
  });

  /// إشعار بعينه بروابط مرفقاته.
  Future<AppNotification> detail(String id);

  /// يخفيه من قائمة المستخدم وحده.
  Future<void> hide(String id);

  /// يخفي كل المقروء.
  Future<void> hideRead();

  /// أنواع الإشعارات ومجموعاتها كما يعرّفها السيرفر.
  Future<NotificationCatalog> catalog();

  Future<Set<String>> mutedTypes();

  Future<Set<String>> setMutedTypes(Set<String> types);

  Future<void> markRead(String id);

  Future<void> markAllRead();

  Future<void> acknowledge(String id);

  /// بث لحظي يعيد الاتصال وحده بانتظار متزايد ما دام هناك مستمع.
  Stream<NotificationEvent> events();
}
