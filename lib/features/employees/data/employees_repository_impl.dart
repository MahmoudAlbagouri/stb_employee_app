import 'package:decimal/decimal.dart';
import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../../../core/labor/labor_labels.dart';
import '../domain/employee_file.dart';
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

  @override
  Future<EmployeeFile> file(String id) async {
    final (json, labels) = await (
      _api.getMap('/employees/$id'),
      fetchLaborLabels(_api),
    ).wait;
    return parseEmployeeFile(json, labels);
  }
}

EmployeeFile parseEmployeeFile(JsonMap json, JsonMap labels) {
  final contract = json.mapOrNull('contract');
  final salary = json.mapList('salaries').firstOrNull;
  return EmployeeFile(
    id: json.str('id'),
    name: json.str('fullName'),
    status: EmployeeStatus.parse(json.str('status')),
    code: json.strOrNull('employeeCode'),
    jobTitle: json.strOrNull('jobTitle'),
    departmentName: json.obj('department').strOrNull('name'),
    branchName: json.obj('branch').strOrNull('name'),
    managerName: json.obj('manager').strOrNull('fullName'),
    shiftName: json.obj('shift').strOrNull('name'),
    phone: json.strOrNull('phone'),
    email: json.obj('user').strOrNull('email'),
    nationalId: json.strOrNull('nationalId'),
    photoUrl: json.obj('photo').strOrNull('url'),
    nationalityLabel: labels
        .obj('nationality')
        .strOrNull(json.str('nationalityType')),
    residencyLabel: labels.strOrNull('residency'),
    residencyExpiry: json.day('iqamaExpiryDate'),
    contract: contract == null
        ? null
        : EmployeeContract(
            type: contract.strOrNull('contractType'),
            startDate: contract.day('startDate'),
            endDate: contract.day('endDate'),
            annualLeaveDays: contract.intOrNull('annualLeaveDays'),
          ),
    salary: salary == null
        ? null
        : EmployeeSalary(
            basic: salary.money('basicSalary'),
            allowances: [
              'housingAllowance',
              'transportAllowance',
              'otherAllowances',
            ].fold(Decimal.zero, (sum, key) => sum + salary.money(key)),
            total: salary.money('totalSalary'),
          ),
    leaves: [
      for (final leave in json.mapList('leaveRequests'))
        EmployeeLeave(
          id: leave.str('id'),
          typeName: leave.obj('leaveType').str('name', 'إجازة'),
          status: leave.str('status'),
          startDate: leave.day('startDate'),
          endDate: leave.day('endDate'),
        ),
    ],
  );
}
