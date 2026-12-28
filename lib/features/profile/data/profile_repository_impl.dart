import 'package:stb_core/network/api_client.dart';
import 'package:stb_core/utils/json.dart';

import '../../../core/labor/labor_labels.dart';
import '../domain/employee_profile.dart';
import '../domain/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<EmployeeProfile> me() async {
    final (json, labels) = await (
      _api.getMap('/profile/me'),
      fetchLaborLabels(_api),
    ).wait;
    final personal = json.obj('personal');
    final user = personal.obj('user');
    final employee = personal.mapOrNull('employee');
    final hr = json.obj('hr');
    final financial = json.obj('financial');
    final summary = financial.obj('stats').obj('summary');

    return EmployeeProfile(
      displayName: employee?.strOrNull('fullName') ?? user.str('username'),
      email: user.str('email'),
      roleName: user.strOrNull('role'),
      employeeCode: employee?.strOrNull('employeeCode'),
      jobTitle: employee?.strOrNull('jobTitle'),
      departmentName: employee?.mapOrNull('department')?.strOrNull('name'),
      phone: employee?.strOrNull('phone'),
      joinDate: employee?.day('joinDate'),
      branchName: employee?.strOrNull('branchName'),
      managerName: employee?.strOrNull('managerName'),
      photoUrl: employee?.mapOrNull('photo')?.strOrNull('url'),
      nationalityLabel: labels
          .obj('nationality')
          .strOrNull(employee?.str('nationalityType') ?? ''),
      residencyLabel: labels.strOrNull('residency'),
      residencyExpiry: employee?.day('iqamaExpiryDate'),
      contract: _contract(hr.mapOrNull('contract')),
      leaveBalance: _leaveBalance(hr.mapOrNull('leaveBalance')),
      salary: _salary(financial.mapOrNull('salary')),
      bonuses: employee == null
          ? null
          : _bonuses(financial.mapOrNull('bonuses')),
      totalDebt: summary.money('totalDebt'),
      debtToSalaryRatio: summary.integer('debtToSalaryRatio'),
    );
  }

  /// بلا عقد يعيد السيرفر حالته فقط، بلا معرّف.
  ContractInfo? _contract(JsonMap? json) {
    if (json == null || json.strOrNull('id') == null) return null;
    return ContractInfo(
      statusLabel: json.str('statusLabel'),
      isExpiringSoon: json.flag('isExpiringSoon'),
      daysUntilExpiry: json.intOrNull('daysUntilExpiry'),
      endDate: json.day('endDate'),
    );
  }

  LeaveBalance? _leaveBalance(JsonMap? json) {
    if (json == null) return null;
    return LeaveBalance(
      year: json.integer('year'),
      totalAllowance: json.doubleOrNull('totalAllowance') ?? 0,
      consumedDays: json.doubleOrNull('consumedDays') ?? 0,
      remaining: json.doubleOrNull('remaining') ?? 0,
    );
  }

  ProfileBonuses? _bonuses(JsonMap? json) {
    if (json == null) return null;
    return ProfileBonuses(
      total: json.money('total'),
      items: [
        for (final row in json.mapList('items'))
          ProfileBonus(
            id: row.str('id'),
            amount: row.money('amount'),
            payoutDate: row.day('payoutDate'),
            notes: row.strOrNull('notes'),
            isPaid: row.flag('isPaid'),
          ),
      ],
    );
  }

  SalaryInfo? _salary(JsonMap? json) {
    if (json == null) return null;
    return SalaryInfo(
      basic: json.money('basic'),
      allowances: json.money('allowances'),
      total: json.money('total'),
    );
  }
}
