import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

/// نوع إجازة من أنواع الشركة (`GET /leaves/types?scope=self`): الشركة تعرّفها
/// وتحدد حدودها، والتطبيق يعرض ما يسمح به النوع.
class LeaveTypeOption extends Equatable {
  const LeaveTypeOption({
    required this.id,
    required this.code,
    required this.name,
    required this.kind,
    this.allowHalfDay = false,
    this.allowHours = false,
    this.requiresAttachment = false,
    this.workingDaysOnly = false,
    this.maxDaysPerRequest,
  });

  factory LeaveTypeOption.fromJson(JsonMap json) => LeaveTypeOption(
    id: json.str('id'),
    code: json.str('code'),
    name: json.str('name', 'إجازة'),
    kind: json.str('kind', 'other'),
    allowHalfDay: json.flag('allowHalfDay'),
    allowHours: json.flag('allowHours'),
    requiresAttachment: json.flag('requiresAttachment'),
    workingDaysOnly: json.strOrNull('countMode') == 'working',
    maxDaysPerRequest: json.intOrNull('maxDaysPerRequest'),
  );

  final String id;
  final String code;
  final String name;

  /// صنفه: annual، casual، sick… (السنوية والعارضة من رصيد السنوية)
  final String kind;
  final bool allowHalfDay;
  final bool allowHours;
  final bool requiresAttachment;

  /// تُعدّ أيام العمل فقط (بلا الراحة والعطلات)
  final bool workingDaysOnly;
  final int? maxDaysPerRequest;

  bool get isAnnual => kind == 'annual';

  @override
  List<Object?> get props => [
    id,
    code,
    name,
    kind,
    allowHalfDay,
    allowHours,
    requiresAttachment,
    workingDaysOnly,
    maxDaysPerRequest,
  ];
}

/// رصيد نوع في سنة خدمة الموظف الحالية (`GET /leaves/my-balances`).
class LeaveTypeBalance extends Equatable {
  const LeaveTypeBalance({
    required this.leaveTypeId,
    required this.usedDays,
    required this.pendingDays,
    this.remainingDays,
    this.timesUsed = 0,
    this.maxTimes,
    this.eligibleFrom,
  });

  factory LeaveTypeBalance.fromJson(JsonMap json) => LeaveTypeBalance(
    leaveTypeId: json.str('leaveTypeId'),
    usedDays: json.money('usedDays'),
    pendingDays: json.money('pendingDays'),
    remainingDays: json.moneyOrNull('remainingDays'),
    timesUsed: json.integer('timesUsed'),
    maxTimes: json.intOrNull('maxTimes'),
    eligibleFrom: json.day('eligibleFrom'),
  );

  final String leaveTypeId;
  final Decimal usedDays;
  final Decimal pendingDays;

  /// ما بقي له أن يطلبه بعد المعتمد والمعلّق؛ `null` = بلا حد سنوي
  final Decimal? remainingDays;
  final int timesUsed;
  final int? maxTimes;

  /// لم يكمل مدة الخدمة اللازمة: أول يوم يحق له فيه
  final DateTime? eligibleFrom;

  @override
  List<Object?> get props => [
    leaveTypeId,
    usedDays,
    pendingDays,
    remainingDays,
    timesUsed,
    maxTimes,
    eligibleFrom,
  ];
}

/// أنواع النموذج وأرصدتها معاً.
class LeaveOptions extends Equatable {
  const LeaveOptions({required this.types, this.balances = const []});

  final List<LeaveTypeOption> types;
  final List<LeaveTypeBalance> balances;

  LeaveTypeBalance? balanceOf(String typeId) {
    for (final balance in balances) {
      if (balance.leaveTypeId == typeId) return balance;
    }
    return null;
  }

  /// النوع المختار أولاً: السنوية إن وُجدت
  LeaveTypeOption? get initial {
    for (final type in types) {
      if (type.isAnnual) return type;
    }
    return types.isEmpty ? null : types.first;
  }

  @override
  List<Object?> get props => [types, balances];
}

/// مدة الطلب: أيام كاملة، أو نصف يوم، أو ساعات من يوم واحد.
enum LeaveSpan {
  full('أيام كاملة'),
  firstHalf('النصف الأول'),
  secondHalf('النصف الثاني'),
  hours('ساعات');

  const LeaveSpan(this.label);

  final String label;

  bool get isPartial => this != full;

  /// قيمة `halfDay` في السيرفر
  String? get halfDay => switch (this) {
    firstHalf => 'first',
    secondHalf => 'second',
    _ => null,
  };

  /// ما يسمح به [type] من المدد
  static List<LeaveSpan> allowedBy(LeaveTypeOption type) => [
    full,
    if (type.allowHalfDay) ...[firstHalf, secondHalf],
    if (type.allowHours) hours,
  ];
}

/// طلب إجازة قبل إرساله. النصف والساعات في يوم واحد ([startDate]).
class LeaveDraft extends Equatable {
  const LeaveDraft({
    required this.leaveTypeId,
    required this.startDate,
    required this.endDate,
    this.span = LeaveSpan.full,
    this.fromTime,
    this.toTime,
    this.attachmentIds = const [],
    this.reason,
  });

  final String leaveTypeId;
  final DateTime startDate;
  final DateTime endDate;
  final LeaveSpan span;

  /// الساعات: لحظتا البداية والنهاية (بتوقيت الشركة محوّلتين)
  final DateTime? fromTime;
  final DateTime? toTime;
  final List<String> attachmentIds;
  final String? reason;

  @override
  List<Object?> get props => [
    leaveTypeId,
    startDate,
    endDate,
    span,
    fromTime,
    toTime,
    attachmentIds,
    reason,
  ];
}
