import 'package:intl/intl.dart';
import 'package:stb_core/network/api_client.dart';

import '../domain/delegation.dart';
import '../domain/delegations_repository.dart';

class DelegationsRepositoryImpl implements DelegationsRepository {
  const DelegationsRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<Delegation>> mine() => _list('/delegations/mine');

  @override
  Future<List<Delegation>> all() => _list('/delegations');

  Future<List<Delegation>> _list(String path) async =>
      (await _api.getList(path)).map(Delegation.fromJson).toList();

  @override
  Future<void> revoke(String id) => _api.delete('/delegations/$id');

  @override
  Future<SubstituteOptions> substitutes({
    required String employeeId,
    required DateTime from,
    required DateTime to,
  }) async {
    final day = DateFormat('yyyy-MM-dd');
    return SubstituteOptions.fromJson(
      await _api.getMap(
        '/delegations/substitutes/$employeeId',
        query: {'from': day.format(from), 'to': day.format(to)},
      ),
    );
  }
}
