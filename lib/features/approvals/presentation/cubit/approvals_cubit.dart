import 'package:stb_core/error/app_failure.dart';
import 'package:stb_core/state/resource_cubit.dart';

import '../../../../core/access/capabilities.dart';
import '../../../requests/domain/request_decision.dart';
import '../../../requests/domain/request_item.dart';
import '../../domain/approvals_repository.dart';

class ApprovalsCubit extends ResourceCubit<List<RequestItem>> {
  ApprovalsCubit(this._repository, Capabilities? Function() capabilities)
    : super(() async {
        final current = capabilities();
        return current == null ? const [] : _repository.pending(current);
      });

  final ApprovalsRepository _repository;

  int get pendingCount => state.dataOrNull?.length ?? 0;

  /// ينفّذ القرار. يعيد الخطأ إن فشل، ليعرضه صاحب الزر.
  Future<AppFailure?> decide(RequestItem item, RequestDecision decision) async {
    try {
      await _repository.decide(item, decision);
      return null;
    } on Object catch (error) {
      return toFailure(error);
    }
  }

  /// يزيل طلباً بُتّ فيه، بعد أن تنتهي حركة خروجه.
  void remove(RequestItem item) {
    final remaining = state.dataOrNull?.where((other) => other.id != item.id);
    if (remaining != null) replace(remaining.toList());
  }
}
