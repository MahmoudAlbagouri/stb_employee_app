import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:stb_core/format/arabic_plural.dart';

class ContractInfo extends Equatable {
  const ContractInfo({
    required this.statusLabel,
    required this.isExpiringSoon,
    this.daysUntilExpiry,
    this.endDate,
  });

  final String statusLabel;
  final bool isExpiringSoon;
  final int? daysUntilExpiry;
  final DateTime? endDate;

  @override
  List<Object?> get props => [
    statusLabel,
    isExpiringSoon,
    daysUntilExpiry,
    endDate,
  ];
}

class LeaveBalance extends Equatable {
  const LeaveBalance({
    required this.year,
    required this.totalAllowance,
    required this.consumedDays,
    required this.remaining,
  });

  final int year;
  final double totalAllowance;
  final double consumedDays;
  final double remaining;

  /// «12 يوماً»، وبكسرها إن وُجد: «12.5 يوم»
  String get remainingLabel => remaining == remaining.roundToDouble()
      ? daysLabel(remaining.toInt())
      : '${remaining.toStringAsFixed(1)} يوم';

  /// نسبة المتبقي من الرصيد الكلي، من 0 إلى 1.
  double get remainingShare =>
      totalAllowance > 0 ? remaining / totalAllowance : 0;

  @override
  List<Object?> get props => [year, totalAllowance, consumedDays, remaining];
}

class SalaryInfo extends Equatable {
  const SalaryInfo({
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

/// ملف المستخدم الحالي. مستخدم بلا ملف موظف له اسم حسابه فقط.
class EmployeeProfile extends Equatable {
  const EmployeeProfile({
    required this.displayName,
    required this.email,
    required this.totalDebt,
    required this.debtToSalaryRatio,
    this.roleName,
    this.employeeCode,
    this.jobTitle,
    this.departmentName,
    this.phone,
    this.joinDate,
    this.branchName,
    this.managerName,
    this.photoUrl,
    this.nationalityLabel,
    this.residencyLabel,
    this.residencyExpiry,
    this.contract,
    this.leaveBalance,
    this.salary,
  });

  final String displayName;
  final String email;
  final String? roleName;
  final String? employeeCode;
  final String? jobTitle;
  final String? departmentName;
  final String? phone;
  final DateTime? joinDate;
  final String? branchName;
  final String? managerName;
  final String? photoUrl;

  /// بمسميات دولة الشركة: «مصري»، «غير سعودي»
  final String? nationalityLabel;

  /// وثيقة الوافد باسمها في دولة الشركة (إقامة، تصريح عمل…) وانتهاؤها
  final String? residencyLabel;
  final DateTime? residencyExpiry;
  final ContractInfo? contract;
  final LeaveBalance? leaveBalance;
  final SalaryInfo? salary;
  final Decimal totalDebt;
  final int debtToSalaryRatio;

  @override
  List<Object?> get props => [
    displayName,
    email,
    roleName,
    employeeCode,
    jobTitle,
    departmentName,
    phone,
    joinDate,
    branchName,
    managerName,
    photoUrl,
    nationalityLabel,
    residencyLabel,
    residencyExpiry,
    contract,
    leaveBalance,
    salary,
    totalDebt,
    debtToSalaryRatio,
  ];
}
