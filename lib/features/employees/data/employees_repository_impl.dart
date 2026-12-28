import 'package:stb_core/network/api_client.dart';

import '../domain/employee_ref.dart';

class EmployeesRepositoryImpl implements EmployeesRepository {
  const EmployeesRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<List<EmployeeRef>> active() async {
    final rows = await _api.getList(
      '/employees/filter',
      query: {'status': 'active'},
    );
    return rows.map(EmployeeRef.fromJson).toList();
  }
}
