import 'package:equatable/equatable.dart';

/// لماذا رُفض الطلب: قائمة الباك إند الثابتة (`reject-reasons.ts`).
enum RejectReason {
  coverage('لا بديل يغطي مكانه'),
  workload('ضغط عمل في هذه الفترة'),
  balance('الرصيد أو السقف لا يسمح'),
  budget('لا تتسع له الميزانية'),
  policy('يخالف سياسة الشركة'),
  documents('مستندات ناقصة'),
  duplicate('طلب مكرر'),
  other('سبب آخر');

  const RejectReason(this.label);

  final String label;

  static RejectReason? parse(String? value) {
    for (final reason in values) {
      if (reason.name == value) return reason;
    }
    return null;
  }
}

/// بأي صفة يقرر صاحب القرار (`ApprovalCapacity`).
String capacityLabel(String? capacity) => switch (capacity) {
  'manager' => 'المدير المباشر',
  'upper_manager' => 'مدير أعلى في الهيكل',
  'department_head' => 'مدير القسم',
  'substitute' => 'بديل عن المدير في إجازته',
  'permission' => 'صاحب صلاحية الاعتماد',
  'admin' => 'مدير الشركة',
  _ => 'معتمِد',
};

/// صلاحيات البديل خلال الإجازة.
enum SubstituteMode {
  same('نفس صلاحيات الغائب', 'كل ما يملكه دوره، من أول يوم في الإجازة لآخرها'),
  custom('صلاحيات محددة', 'تختارها من القائمة'),
  none('بلا صلاحيات', 'يُسجَّل بديلاً ويقرر في طلبات فريق الغائب فقط');

  const SubstituteMode(this.label, this.hint);

  final String label;
  final String hint;

  static SubstituteMode parse(String? value) =>
      values.firstWhere((mode) => mode.name == value, orElse: () => none);
}

/// البديل المختار.
class SubstituteChoice extends Equatable {
  const SubstituteChoice({
    required this.employeeId,
    required this.name,
    this.mode = SubstituteMode.none,
    this.permissions = const {},
  });

  final String employeeId;
  final String name;
  final SubstituteMode mode;
  final Set<String> permissions;

  /// قائمة محددة بلا صلاحية واحدة يرفضها السيرفر
  bool get isComplete =>
      mode != SubstituteMode.custom || permissions.isNotEmpty;

  SubstituteChoice copyWith({SubstituteMode? mode, Set<String>? permissions}) =>
      SubstituteChoice(
        employeeId: employeeId,
        name: name,
        mode: mode ?? this.mode,
        permissions: permissions ?? this.permissions,
      );

  Map<String, Object> toJson() => {
    'employeeId': employeeId,
    'mode': mode.name,
    if (mode == SubstituteMode.custom) 'permissions': permissions.toList(),
  };

  @override
  List<Object?> get props => [employeeId, name, mode, permissions];
}

/// قرار في طلب.
class RequestDecision extends Equatable {
  const RequestDecision({
    required this.approve,
    this.notes,
    this.reason,
    this.substitute,
    this.setsSubstitute = false,
  });

  final bool approve;
  final String? notes;

  /// سبب الرفض، ولا يُرسل مع الاعتماد
  final RejectReason? reason;

  /// `null` مع [setsSubstitute] = بلا بديل
  final SubstituteChoice? substitute;

  /// هل يُرسل اختيار البديل أصلاً (إجازة تُعتمد)؛ غيابه = كما في الطلب
  final bool setsSubstitute;

  Map<String, Object?> toJson() => {
    'status': approve ? 'approved' : 'rejected',
    'notes': ?notes,
    if (!approve) 'reasonCode': ?reason?.name,
    if (approve && setsSubstitute) 'substitute': substitute?.toJson(),
  };

  @override
  List<Object?> get props => [
    approve,
    notes,
    reason,
    substitute,
    setsSubstitute,
  ];
}
