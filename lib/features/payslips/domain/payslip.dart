import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

/// قسيمة راتب في القائمة. لا تظهر إلا بعد تأكيد صرف المسير.
class PayslipSummary extends Equatable {
  const PayslipSummary({
    required this.id,
    required this.month,
    required this.year,
    required this.netSalary,
    this.paymentDate,
  });

  final String id;
  final int month;
  final int year;
  final Decimal netSalary;
  final DateTime? paymentDate;

  @override
  List<Object?> get props => [id, month, year, netSalary, paymentDate];
}

class PayslipLine extends Equatable {
  const PayslipLine({required this.label, required this.amount});

  final String label;
  final Decimal amount;

  @override
  List<Object?> get props => [label, amount];
}

/// فرع تأمين في القسيمة بنسبتي شهره (معاشات، تعطل، أخطار مهنية…).
class InsuranceLine extends Equatable {
  const InsuranceLine({
    required this.name,
    required this.base,
    required this.employeeRate,
    required this.employerRate,
    required this.employee,
    required this.employer,
  });

  final String name;

  /// الأجر الذي حُسبت عليه
  final Decimal base;
  final Decimal employeeRate;
  final Decimal employerRate;
  final Decimal employee;
  final Decimal employer;

  @override
  List<Object?> get props => [
    name,
    base,
    employeeRate,
    employerRate,
    employee,
    employer,
  ];
}

/// كيف حُسبت ضريبة الشهر: من أول السنة حتى الشهر، ناقص ما خُصم قبله.
class PayslipTax extends Equatable {
  const PayslipTax({
    required this.name,
    required this.category,
    required this.base,
    required this.exemption,
    required this.annualNet,
    required this.annualTax,
    required this.dueToDate,
    required this.withheldBefore,
    required this.tax,
    required this.carried,
    required this.isFirstMonth,
  });

  final String name;

  /// `main` · `disabled` · `secondary` (نسبة واحدة) · `exempt`
  final String category;

  /// وعاء الشهر بعد حصة التأمينات
  final Decimal base;
  final Decimal exemption;

  /// ما يخضع في السنة بعد الإعفاء، وضريبته
  final Decimal annualNet;
  final Decimal annualTax;

  /// المستحق من أول السنة، وما خُصم قبل هذا الشهر
  final Decimal dueToDate;
  final Decimal withheldBefore;

  /// سالبة = رد ما زاد خصمه
  final Decimal tax;

  /// زاد خصمه ويُستنفد من الأشهر التالية
  final Decimal carried;

  /// أول شهر له في السنة: المستحق هو ضريبة الشهر
  final bool isFirstMonth;

  bool get isExempt => category == 'exempt';
  bool get isFlat => category == 'secondary';

  @override
  List<Object?> get props => [
    name,
    category,
    base,
    exemption,
    annualNet,
    annualTax,
    dueToDate,
    withheldBefore,
    tax,
    carried,
    isFirstMonth,
  ];
}

class PayslipDetail extends Equatable {
  const PayslipDetail({
    required this.summary,
    required this.earnings,
    required this.deductions,
    required this.totalEarnings,
    required this.totalDeductions,
    required this.absenceDays,
    required this.lateMinutes,
    required this.overtimeMinutes,
    required this.insuranceName,
    required this.insuranceEmployer,
    this.insuranceLines = const [],
    this.incomeTax,
    this.notes,
  });

  final PayslipSummary summary;
  final List<PayslipLine> earnings;
  final List<PayslipLine> deductions;
  final Decimal totalEarnings;
  final Decimal totalDeductions;
  final int absenceDays;
  final int lateMinutes;
  final int overtimeMinutes;

  /// اسم النظام في دولة الشركة
  final String insuranceName;

  /// ما تدفعه المنشأة عنه، لا يُخصم منه
  final Decimal insuranceEmployer;
  final List<InsuranceLine> insuranceLines;

  /// `null` = لا ضريبة رواتب في دولة الشركة، أو لم تُفعَّل
  final PayslipTax? incomeTax;
  final String? notes;

  @override
  List<Object?> get props => [
    summary,
    earnings,
    deductions,
    totalEarnings,
    totalDeductions,
    absenceDays,
    lateMinutes,
    overtimeMinutes,
    insuranceName,
    insuranceEmployer,
    insuranceLines,
    incomeTax,
    notes,
  ];
}
