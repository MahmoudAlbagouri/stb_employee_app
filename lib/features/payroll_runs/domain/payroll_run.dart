import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

import 'payroll_review.dart';

/// مسير شهر للشركة كلها: مسودة بلا أثر، ثم يُؤكَّد صرفه مرة واحدة.
class PayrollRun extends Equatable {
  const PayrollRun({
    required this.id,
    required this.month,
    required this.year,
    required this.totalNet,
    required this.totalDeductions,
    required this.employees,
    required this.isDisbursed,
    this.disbursedAt,
    this.disbursedBy,
  });

  final String id;
  final int month;
  final int year;
  final Decimal totalNet;
  final Decimal totalDeductions;
  final int employees;
  final bool isDisbursed;
  final DateTime? disbursedAt;
  final String? disbursedBy;

  @override
  List<Object?> get props => [id, totalNet, employees, isDisbursed];
}

/// بند موظف في المسير، مجمّعاً كما يُقرأ على الجوال.
class PayrollLine extends Equatable {
  const PayrollLine({
    required this.employeeName,
    required this.basic,
    required this.allowances,
    required this.additions,
    required this.deductions,
    required this.net,
    required this.prepaid,
    this.employeeCode,
    this.department,
    this.absenceDays = 0,
    this.lateMinutes = 0,
  });

  final String employeeName;
  final String? employeeCode;
  final String? department;
  final Decimal basic;

  /// السكن والنقل وغيرها
  final Decimal allowances;

  /// الإضافي والمكافآت والتسويات ونهاية الخدمة
  final Decimal additions;

  /// القروض والسلف والغياب والتأخير والإجازة غير المدفوعة
  final Decimal deductions;

  /// استلمه قبل المسير: يخرج من الصافي وليس خصماً عليه
  final Decimal prepaid;
  final Decimal net;
  final int absenceDays;
  final int lateMinutes;

  @override
  List<Object?> get props => [employeeName, employeeCode, net];
}

class PayrollRunDetail {
  const PayrollRunDetail({required this.run, required this.lines});

  final PayrollRun run;

  /// الأعلى صافياً أولاً
  final List<PayrollLine> lines;
}

abstract interface class PayrollRunsRepository {
  Future<List<PayrollRun>> runs();

  Future<PayrollRunDetail> run(String id);

  /// مراجعة المسودة قبل صرفها.
  Future<PayrollReview> review(String id);

  /// مسودة شهر: لا يُعدّ لشهر مستقبلي ولا يتكرر لنفس الشهر.
  Future<String> prepare({required int month, required int year});

  /// تأكيد الصرف: لا رجوع فيه.
  Future<void> disburse(String id);

  /// حذف مسودة لم تُصرف، ليُعاد إعداد شهرها.
  Future<void> deleteDraft(String id);
}
