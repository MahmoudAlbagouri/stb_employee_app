import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../domain/app_user.dart';

class UsersRepositoryImpl implements UsersRepository {
  const UsersRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<AppUser>> users() async {
    final rows = await _api.getList('/users');
    return [
      for (final row in rows)
        AppUser(
          id: row.str('id'),
          username: row.str('username'),
          email: row.str('email'),
          status: AccountStatus.parse(row.strOrNull('status')),
          isCompanyAdmin: row.flag('isSuperAdmin'),
          roleName: row.obj('role').strOrNull('name'),
          branches: [
            for (final branch in row.mapList('branches')) branch.str('name'),
          ],
        ),
    ];
  }

  @override
  Future<void> setStatus(String id, AccountStatus status) =>
      _api.patch('/users/$id', body: {'status': status.name});
}
