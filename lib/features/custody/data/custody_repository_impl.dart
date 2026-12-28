import 'package:stb_core/network/api_client.dart';

import '../domain/custody_item.dart';
import '../domain/custody_repository.dart';

class CustodyRepositoryImpl implements CustodyRepository {
  const CustodyRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<CustodyItem>> mine() async =>
      (await _api.getList('/custody/me')).map(CustodyItem.fromJson).toList();

  @override
  Future<CustodyItem> acknowledge(String id) async =>
      CustodyItem.fromJson(await _api.postMap('/custody/me/$id/acknowledge'));
}
