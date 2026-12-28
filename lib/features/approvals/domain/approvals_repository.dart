import '../../../core/access/capabilities.dart';
import '../../requests/domain/request_decision.dart';
import '../../requests/domain/request_item.dart';

abstract interface class ApprovalsRepository {
  /// ما ينتظر قراري: فريقي في الهيكل، من أنوب عنه، وما تعتمده صلاحياتي —
  /// ومعه المكافآت المعلّقة. الأقدم أولاً.
  Future<List<RequestItem>> pending(Capabilities capabilities);

  Future<void> decide(RequestItem item, RequestDecision decision);
}
