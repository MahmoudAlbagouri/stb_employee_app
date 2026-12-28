import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

/// حالة العهدة (قائمة السيرفر الثابتة).
enum CustodyStatus {
  issued('في عهدتك'),
  returned('أُعيدت'),
  lost('مفقودة');

  const CustodyStatus(this.label);
  final String label;

  static CustodyStatus parse(String? value) => CustodyStatus.values.firstWhere(
    (status) => status.name == value,
    orElse: () => CustodyStatus.issued,
  );
}

const _categoryLabels = {
  'laptop': 'حاسب محمول',
  'phone': 'جوال',
  'sim': 'شريحة اتصال',
  'vehicle': 'سيارة',
  'keys': 'مفاتيح',
  'access_card': 'بطاقة دخول',
  'tools': 'أدوات عمل',
  'equipment': 'معدات وأجهزة',
  'uniform': 'زي العمل',
  'documents': 'مستندات أصلية',
};
const _returnLabels = {'good': 'سليمة', 'fair': 'مستعملة', 'damaged': 'تالفة'};
const _lossLabels = {
  'lost': 'ضاعت',
  'stolen': 'سُرقت',
  'destroyed': 'تلفت تماماً',
  'not_returned': 'لم تُعَد',
};

/// عهدة سُلّمت للموظف (`GET /custody/me`): يقرّ باستلامها مرة واحدة.
class CustodyItem extends Equatable {
  const CustodyItem({
    required this.id,
    required this.name,
    required this.category,
    required this.status,
    this.serialNumber,
    this.issuedOn,
    this.expectedReturnOn,
    this.acknowledgedAt,
    this.closedOn,
    this.returnCondition,
    this.lossReason,
    this.overdue = false,
  });

  factory CustodyItem.fromJson(JsonMap json) => CustodyItem(
    id: json.str('id'),
    name: json.str('name'),
    category: json.str('category', 'other'),
    status: CustodyStatus.parse(json.strOrNull('status')),
    serialNumber: json.strOrNull('serialNumber'),
    issuedOn: json.day('issuedOn'),
    expectedReturnOn: json.day('expectedReturnOn'),
    acknowledgedAt: json.instant('acknowledgedAt'),
    closedOn: json.day('closedOn'),
    returnCondition: json.strOrNull('returnCondition'),
    lossReason: json.strOrNull('lossReason'),
    overdue: json['overdue'] == true,
  );

  final String id;
  final String name;
  final String category;
  final CustodyStatus status;
  final String? serialNumber;
  final DateTime? issuedOn;
  final DateTime? expectedReturnOn;
  final DateTime? acknowledgedAt;
  final DateTime? closedOn;
  final String? returnCondition;
  final String? lossReason;
  final bool overdue;

  String get categoryLabel => _categoryLabels[category] ?? 'أخرى';

  /// في عهدته ولم يقرّ بعد
  bool get needsAcknowledgement =>
      status == CustodyStatus.issued && acknowledgedAt == null;

  /// «أُعيدت تالفة» أو «مفقودة: ضاعت»
  String get statusText => switch (status) {
    CustodyStatus.returned when _returnLabels[returnCondition] != null =>
      'أُعيدت ${_returnLabels[returnCondition]}',
    CustodyStatus.lost when _lossLabels[lossReason] != null =>
      'مفقودة: ${_lossLabels[lossReason]}',
    _ => status.label,
  };

  @override
  List<Object?> get props => [id, status, acknowledgedAt, closedOn];
}
