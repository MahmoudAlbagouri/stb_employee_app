import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../../../core/access/capabilities.dart';
import '../../requests/domain/request_decision.dart';
import '../../requests/domain/request_item.dart';
import '../../requests/domain/requests_repository.dart';
import '../domain/approvals_repository.dart';

class ApprovalsRepositoryImpl implements ApprovalsRepository {
  const ApprovalsRepositoryImpl(this._api, this._requests);

  static const _pending = 'pending';

  final ApiClient _api;
  final RequestsRepository _requests;

  @override
  Future<List<RequestItem>> pending(Capabilities capabilities) async {
    final results = await Future.wait([
      if (capabilities.decidesRequests)
        _requests.inbox().then((page) => page.items),
      if (capabilities.approvesBonuses) _bonuses(),
    ]);
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    return results.expand((group) => group).toList()
      ..sort((a, b) => (a.date ?? epoch).compareTo(b.date ?? epoch));
  }

  Future<List<RequestItem>> _bonuses() async {
    final rows = await _api.getList('/bonuses');
    return rows
        .where((row) => row.strOrNull('status') == _pending)
        .map(_bonus)
        .toList();
  }

  @override
  Future<void> decide(RequestItem item, RequestDecision decision) =>
      item.kind == RequestKind.bonus
      // المكافأة تقررها صلاحيتها من مسارها: بلا ملاحظة ولا سبب
      ? _api.patch(
          '/bonuses/${item.id}/status',
          body: {'status': decision.approve ? 'approved' : 'rejected'},
        )
      : _requests.decide(item.kind, item.id, decision);

  RequestItem _bonus(JsonMap json) => RequestItem(
    id: json.str('id'),
    kind: RequestKind.bonus,
    status: RequestStatus.pending,
    employee: RequestEmployee.fromJson(json.obj('employee')),
    date: json.instant('createdAt'),
    reason: json.strOrNull('notes'),
    amount: json.money('amount'),
    startDate: json.day('payoutDate'),
  );
}
