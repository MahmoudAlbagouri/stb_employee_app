import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/org_node.dart';

class OrgChartRepositoryImpl implements OrgChartRepository {
  const OrgChartRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<OrgTree> tree() async {
    final json = await _api.getMap('/org-chart');
    return OrgTree(json.mapList('nodes').map(OrgNode.fromJson).toList());
  }
}
