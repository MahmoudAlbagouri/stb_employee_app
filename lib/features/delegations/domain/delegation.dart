import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

import '../../requests/domain/request_decision.dart';

/// صلاحيات موظف غائب فُوّضت لبديله مدة إجازته.
class Delegation extends Equatable {
  const Delegation({
    required this.id,
    required this.fromEmployeeId,
    required this.fromName,
    required this.toName,
    required this.mode,
    required this.permissionsCount,
    this.startDate,
    this.endDate,
    this.grantedByName,
    this.revokedAt,
  });

  factory Delegation.fromJson(JsonMap json) {
    final from = json.obj('fromEmployee');
    return Delegation(
      id: json.str('id'),
      fromEmployeeId: from.str('id', json.str('fromEmployeeId')),
      fromName: from.str('fullName', 'موظف'),
      toName: json.obj('toEmployee').str('fullName', 'موظف'),
      mode: SubstituteMode.parse(json.strOrNull('mode')),
      permissionsCount: json.strList('permissions').length,
      startDate: json.day('startDate'),
      endDate: json.day('endDate'),
      grantedByName: json.strOrNull('grantedByName'),
      revokedAt: json.instant('revokedAt'),
    );
  }

  final String id;
  final String fromEmployeeId;
  final String fromName;
  final String toName;
  final SubstituteMode mode;
  final int permissionsCount;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? grantedByName;
  final DateTime? revokedAt;

  /// `today` يوم الشركة بلا وقت
  DelegationStatus statusOn(DateTime today) {
    if (revokedAt != null) return DelegationStatus.revoked;
    final start = startDate;
    final end = endDate;
    final day = DateTime.utc(today.year, today.month, today.day);
    if (end != null && end.isBefore(day)) return DelegationStatus.ended;
    if (start != null && start.isAfter(day)) return DelegationStatus.upcoming;
    return DelegationStatus.running;
  }

  @override
  List<Object?> get props => [
    id,
    fromEmployeeId,
    fromName,
    toName,
    mode,
    permissionsCount,
    startDate,
    endDate,
    grantedByName,
    revokedAt,
  ];
}

enum DelegationStatus {
  running('سارٍ'),
  upcoming('قادم'),
  ended('انتهى'),
  revoked('أُلغي');

  const DelegationStatus(this.label);

  final String label;

  bool get canRevoke => this == running || this == upcoming;
}

/// من يصلح بديلاً في فترة.
class SubstituteCandidate extends Equatable {
  const SubstituteCandidate({
    required this.id,
    required this.name,
    required this.hasAccount,
    required this.isManager,
    required this.isTeammate,
    required this.onLeave,
    this.code,
    this.jobTitle,
    this.departmentName,
  });

  factory SubstituteCandidate.fromJson(JsonMap json) => SubstituteCandidate(
    id: json.str('id'),
    name: json.str('fullName'),
    code: json.strOrNull('employeeCode'),
    jobTitle: json.strOrNull('jobTitle'),
    departmentName: json.strOrNull('departmentName'),
    hasAccount: json.flag('hasAccount'),
    isManager: json.flag('isManager'),
    isTeammate: json.flag('isTeammate'),
    onLeave: json.flag('onLeave'),
  );

  final String id;
  final String name;
  final String? code;
  final String? jobTitle;
  final String? departmentName;

  /// بلا حساب دخول: يُسجَّل بديلاً بلا صلاحيات
  final bool hasAccount;
  final bool isManager;
  final bool isTeammate;

  /// في إجازة تتقاطع مع الفترة: لا يصلح
  final bool onLeave;

  bool matches(String query) =>
      name.contains(query) ||
      (code?.contains(query) ?? false) ||
      (departmentName?.contains(query) ?? false);

  @override
  List<Object?> get props => [
    id,
    name,
    code,
    jobTitle,
    departmentName,
    hasAccount,
    isManager,
    isTeammate,
    onLeave,
  ];
}

class PermissionOption extends Equatable {
  const PermissionOption({
    required this.name,
    required this.label,
    required this.held,
  });

  factory PermissionOption.fromJson(JsonMap json) => PermissionOption(
    name: json.str('name'),
    label: json.str('labelAr', json.str('name')),
    held: json.flag('held'),
  );

  final String name;
  final String label;

  /// يملكها الغائب
  final bool held;

  @override
  List<Object?> get props => [name, label, held];
}

/// ما تحتاجه شاشة اختيار البديل.
class SubstituteOptions extends Equatable {
  const SubstituteOptions({
    required this.absentName,
    required this.absentCanBeCopied,
    required this.candidates,
    required this.permissions,
  });

  factory SubstituteOptions.fromJson(JsonMap json) {
    final employee = json.obj('employee');
    return SubstituteOptions(
      absentName: employee.str('fullName'),
      absentCanBeCopied:
          employee.flag('hasAccount') &&
          !employee.flag('isSuperAdmin') &&
          employee.strOrNull('roleName') != null,
      candidates: json
          .mapList('candidates')
          .map(SubstituteCandidate.fromJson)
          .toList(),
      permissions: json
          .mapList('permissions')
          .map(PermissionOption.fromJson)
          .toList(),
    );
  }

  final String absentName;

  /// صلاحيات مدير الشركة أو من بلا حساب أو مسمى لا تُنسخ
  final bool absentCanBeCopied;
  final List<SubstituteCandidate> candidates;

  /// ما يحق لمن يمنح أن يمنحه
  final List<PermissionOption> permissions;

  @override
  List<Object?> get props => [
    absentName,
    absentCanBeCopied,
    candidates,
    permissions,
  ];
}
