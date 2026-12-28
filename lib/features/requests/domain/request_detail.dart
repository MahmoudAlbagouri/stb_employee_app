import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

import '../../../core/details/detail_field.dart';
import '../../files/domain/app_file.dart';
import 'request_decision.dart';
import 'request_item.dart';

enum ApprovalStepStatus {
  done('تم'),
  pending('بانتظار القرار'),
  approved('وافق'),
  rejected('رفض'),
  skipped('تُجووز');

  const ApprovalStepStatus(this.label);

  final String label;

  static ApprovalStepStatus parse(String? value) => values.firstWhere(
    (status) => status.name == value,
    orElse: () => pending,
  );
}

/// خطوة في مسار الطلب: من كان عليه القرار، ومن قرر فعلاً وبأي صفة.
class ApprovalStep extends Equatable {
  const ApprovalStep({
    required this.kind,
    required this.status,
    this.level,
    this.approverName,
    this.decidedByName,
    this.capacity,
    this.onBehalfOf,
    this.decidedAt,
    this.notes,
    this.reason,
  });

  factory ApprovalStep.fromJson(JsonMap json) => ApprovalStep(
    kind: json.str('kind'),
    status: ApprovalStepStatus.parse(json.strOrNull('status')),
    level: json.intOrNull('level'),
    approverName: json.strOrNull('approverName'),
    decidedByName: json.strOrNull('decidedByName'),
    capacity: json.strOrNull('capacity'),
    onBehalfOf: json.strOrNull('onBehalfOf'),
    decidedAt: json.instant('decidedAt'),
    notes: json.strOrNull('notes'),
    reason: RejectReason.parse(json.strOrNull('reasonCode')),
  );

  /// `submitted` · `manager` · `final`
  final String kind;
  final ApprovalStepStatus status;
  final int? level;
  final String? approverName;
  final String? decidedByName;
  final String? capacity;
  final String? onBehalfOf;
  final DateTime? decidedAt;
  final String? notes;
  final RejectReason? reason;

  bool get isSubmission => kind == 'submitted';

  String get title => switch (kind) {
    'submitted' => 'تقديم الطلب',
    'manager' => (level ?? 1) <= 1 ? 'المدير المباشر' : 'مدير المستوى $level',
    _ => 'الاعتماد النهائي',
  };

  /// «سارة أحمد، بصفته بديل عن مديره (خالد)» — أو من يُنتظر قراره
  String get who {
    final name = decidedByName;
    if (status == ApprovalStepStatus.pending) {
      return 'بانتظار ${approverName ?? 'صاحب صلاحية الاعتماد'}';
    }
    if (status == ApprovalStepStatus.skipped) {
      return approverName == null
          ? 'حُسم الطلب قبل هذه الخطوة'
          : '$approverName — حُسم الطلب قبل دوره';
    }
    if (isSubmission) return name ?? 'النظام';
    final behalf = onBehalfOf == null ? '' : ' ($onBehalfOf)';
    final role = capacity == null ? '' : ' بصفته ${capacityLabel(capacity)}';
    return '${name ?? 'النظام'}$role$behalf';
  }

  @override
  List<Object?> get props => [
    kind,
    status,
    level,
    approverName,
    decidedByName,
    capacity,
    onBehalfOf,
    decidedAt,
    notes,
    reason,
  ];
}

/// البديل المسجّل في الطلب.
class RequestSubstitute extends Equatable {
  const RequestSubstitute({
    required this.id,
    required this.name,
    required this.mode,
    required this.permissions,
  });

  factory RequestSubstitute.fromJson(JsonMap json) => RequestSubstitute(
    id: json.str('id'),
    name: json.str('fullName'),
    mode: SubstituteMode.parse(json.strOrNull('mode')),
    permissions: {
      for (final row in json.mapList('permissions'))
        row.str('name'): row.str('labelAr', row.str('name')),
    },
  );

  final String id;
  final String name;
  final SubstituteMode mode;

  /// الاسم في النظام ← مسماه للعرض
  final Map<String, String> permissions;

  @override
  List<Object?> get props => [id, name, mode, permissions];
}

/// طلب كاملاً: بياناته، مرفقاته، بديله، ومن وافق عليه حسب الهيكل.
class RequestDetail extends Equatable {
  const RequestDetail({
    required this.id,
    required this.kind,
    required this.status,
    required this.employee,
    required this.fields,
    required this.attachments,
    required this.steps,
    required this.canDecide,
    required this.canReopen,
    this.date,
    this.reason,
    this.substitute,
    this.capacity,
    this.onBehalfOf,
    this.from,
    this.to,
  });

  factory RequestDetail.fromJson(JsonMap json, RequestKind kind) {
    final decision = json.obj('decision');
    final period = json.mapOrNull('period');
    final substitute = json.mapOrNull('substitute');
    return RequestDetail(
      id: json.str('id'),
      kind: kind,
      status: RequestStatus.parse(json.strOrNull('status')),
      date: json.instant('createdAt'),
      reason: json.strOrNull('reason'),
      employee: RequestEmployee.fromJson(json.obj('employee')),
      fields: json.mapList('fields').map(DetailField.fromJson).toList(),
      attachments: json.mapList('attachments').map(AppFile.fromJson).toList(),
      substitute: substitute == null
          ? null
          : RequestSubstitute.fromJson(substitute),
      steps: json.mapList('steps').map(ApprovalStep.fromJson).toList(),
      canDecide: decision.flag('allowed'),
      canReopen: decision.flag('reopen'),
      capacity: decision.strOrNull('capacity'),
      onBehalfOf: decision.strOrNull('onBehalfOf'),
      from: period?.day('from'),
      to: period?.day('to'),
    );
  }

  final String id;
  final RequestKind kind;
  final RequestStatus status;
  final RequestEmployee employee;
  final List<DetailField> fields;
  final List<AppFile> attachments;
  final List<ApprovalStep> steps;

  /// لي أن أبتّ فيه الآن
  final bool canDecide;

  /// لي أن ألغي اعتماده (إجازة، أو سلفة لم تُسلَّم)
  final bool canReopen;
  final DateTime? date;
  final String? reason;
  final RequestSubstitute? substitute;

  /// بأي صفة أقرر، وعمّن أنوب
  final String? capacity;
  final String? onBehalfOf;

  /// مدة الإجازة (لاختيار البديل)
  final DateTime? from;
  final DateTime? to;

  /// سلفة معتمدة لم تُسلَّم: السيرفر يعرض «سُلّمت» بعد تسليمها
  bool get isUnpaidAdvance =>
      kind == RequestKind.advance &&
      status == RequestStatus.approved &&
      !fields.any((field) => field.label == 'سُلّمت');

  @override
  List<Object?> get props => [
    id,
    kind,
    status,
    employee,
    fields,
    attachments,
    steps,
    canDecide,
    canReopen,
    date,
    reason,
    substitute,
    capacity,
    onBehalfOf,
    from,
    to,
  ];
}
