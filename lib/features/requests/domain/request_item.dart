import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

/// أنواع الطلبات بأسمائها في السيرفر. المكافأة والخصم تسجّلهما الإدارة: يُعرضان
/// ولا يُطلبان.
enum RequestKind {
  leave('إجازة'),
  advance('سلفة'),
  loan('قرض'),
  resignation('استقالة'),

  /// تصحيح بصمة، إذن، مأمورية، إضافي (نوعه في `detail`)
  attendance('حضور'),
  bonus('مكافأة'),
  deduction('خصم');

  const RequestKind(this.label);

  final String label;

  /// ما يمر بمركز الطلبات (`CENTER_TYPES` في الباك إند)
  static const center = [leave, advance, loan, resignation, attendance];

  static RequestKind? parse(String? value) {
    for (final kind in values) {
      if (kind.name == value) return kind;
    }
    return null;
  }
}

enum RequestStatus {
  pending('قيد الانتظار'),
  approved('معتمد'),
  rejected('مرفوض'),
  paid('مدفوعة'),
  active('جارٍ'),
  completed('مكتمل'),
  cancelled('ملغي');

  const RequestStatus(this.label);

  final String label;

  static RequestStatus parse(String? value) => values.firstWhere(
    (status) => status.name == value,
    orElse: () => pending,
  );
}

/// صاحب الطلب.
class RequestEmployee extends Equatable {
  const RequestEmployee({
    required this.id,
    required this.name,
    this.code,
    this.jobTitle,
    this.departmentName,
    this.branchName,
    this.managerName,
    this.phone,
    this.photoUrl,
  });

  factory RequestEmployee.fromJson(JsonMap json) => RequestEmployee(
    id: json.str('id'),
    name: json.str('fullName', 'موظف'),
    code: json.strOrNull('employeeCode'),
    jobTitle: json.strOrNull('jobTitle'),
    departmentName: json.strOrNull('departmentName'),
    branchName: json.strOrNull('branchName'),
    managerName: json.strOrNull('managerName'),
    phone: json.strOrNull('phone'),
    photoUrl: json.mapOrNull('photo')?.strOrNull('url'),
  );

  final String id;
  final String name;
  final String? code;
  final String? jobTitle;
  final String? departmentName;
  final String? branchName;
  final String? managerName;
  final String? phone;
  final String? photoUrl;

  /// «محاسب · المالية»
  String get subtitle => [?jobTitle, ?departmentName].join(' · ');

  @override
  List<Object?> get props => [
    id,
    name,
    code,
    jobTitle,
    departmentName,
    branchName,
    managerName,
    phone,
    photoUrl,
  ];
}

/// طلب في قائمة: طلباتي، ما ينتظر قراري، أو طلبات الشركة. ما يخص نوعاً واحداً
/// اختياري، وبطاقة العرض تقرأ ما يخص كل نوع.
class RequestItem extends Equatable {
  const RequestItem({
    required this.id,
    required this.kind,
    required this.status,
    required this.employee,
    this.date,
    this.amount,
    this.installmentsCount,
    this.detail,
    this.startDate,
    this.endDate,
    this.awaiting,
    this.reason,
  });

  final String id;
  final RequestKind kind;
  final RequestStatus status;
  final RequestEmployee employee;

  /// تاريخ التقديم
  final DateTime? date;
  final Decimal? amount;
  final int? installmentsCount;

  /// نوع الإجازة كما يكتبه السيرفر: «سنوية»
  final String? detail;

  /// بداية الإجازة أو الخصم، تاريخ السداد، أو تاريخ تقديم الاستقالة
  final DateTime? startDate;

  /// نهاية الإجازة، أو آخر يوم عمل
  final DateTime? endDate;

  /// من عليه القرار الآن
  final String? awaiting;
  final String? reason;

  bool get isPending => status == RequestStatus.pending;

  /// أيام الإجازة شاملة الطرفين
  int get days {
    final start = startDate;
    final end = endDate;
    if (start == null || end == null) return 0;
    return end.difference(start).inDays + 1;
  }

  @override
  List<Object?> get props => [
    id,
    kind,
    status,
    employee,
    date,
    amount,
    installmentsCount,
    detail,
    startDate,
    endDate,
    awaiting,
    reason,
  ];
}
