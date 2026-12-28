import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

/// ملف موظف كما تقرؤه الإدارة من الجوال (عرض فقط؛ التعديل من الويب).
class EmployeeFile extends Equatable {
  const EmployeeFile({
    required this.id,
    required this.name,
    required this.status,
    this.code,
    this.jobTitle,
    this.departmentName,
    this.branchName,
    this.managerName,
    this.shiftName,
    this.phone,
    this.email,
    this.nationalId,
    this.photoUrl,
    this.nationalityLabel,
    this.residencyLabel,
    this.residencyExpiry,
    this.contract,
    this.salary,
    this.leaves = const [],
  });

  final String id;
  final String name;
  final EmployeeStatus status;
  final String? code;
  final String? jobTitle;
  final String? departmentName;
  final String? branchName;
  final String? managerName;
  final String? shiftName;
  final String? phone;
  final String? email;
  final String? nationalId;
  final String? photoUrl;
  final String? nationalityLabel;
  final String? residencyLabel;
  final DateTime? residencyExpiry;
  final EmployeeContract? contract;
  final EmployeeSalary? salary;

  /// الأحدث أولاً
  final List<EmployeeLeave> leaves;

  String get subtitle => [?jobTitle, ?departmentName].join(' · ');

  @override
  List<Object?> get props => [
    id,
    name,
    status,
    phone,
    contract,
    salary,
    leaves,
  ];
}

enum EmployeeStatus {
  active('نشط'),
  inactive('غير نشط'),
  terminated('منتهي الخدمة');

  const EmployeeStatus(this.label);

  final String label;

  static EmployeeStatus parse(String value) =>
      values.asNameMap()[value] ?? EmployeeStatus.active;
}

class EmployeeContract extends Equatable {
  const EmployeeContract({
    this.type,
    this.startDate,
    this.endDate,
    this.annualLeaveDays,
  });

  final String? type;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? annualLeaveDays;

  @override
  List<Object?> get props => [type, startDate, endDate, annualLeaveDays];
}

class EmployeeSalary extends Equatable {
  const EmployeeSalary({
    required this.basic,
    required this.allowances,
    required this.total,
  });

  final Decimal basic;
  final Decimal allowances;
  final Decimal total;

  @override
  List<Object?> get props => [basic, allowances, total];
}

class EmployeeLeave extends Equatable {
  const EmployeeLeave({
    required this.id,
    required this.typeName,
    required this.status,
    this.startDate,
    this.endDate,
  });

  final String id;
  final String typeName;

  /// `pending` · `approved` · `rejected`…
  final String status;
  final DateTime? startDate;
  final DateTime? endDate;

  @override
  List<Object?> get props => [id, typeName, status, startDate, endDate];
}
