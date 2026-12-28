import 'package:equatable/equatable.dart';

/// أنواع طلبات الحضور بأسمائها في السيرفر (`ATTENDANCE_REQUEST_TYPES`).
enum AttendanceRequestType {
  correction('تصحيح بصمة'),
  permission('إذن'),
  mission('مأمورية'),
  overtime('إضافي');

  const AttendanceRequestType(this.label);

  final String label;

  /// صف مركز الطلبات يحمل النوع باسمه في السيرفر
  static AttendanceRequestType? parse(String? name) => values.asNameMap()[name];
}

/// أسباب كل نوع كما يرسلها السيرفر: `{correction: {forgot: 'نسيت البصمة'}}`.
typedef AttendanceReasons = Map<AttendanceRequestType, Map<String, String>>;

/// طلب حضور قبل إرساله. الحقول بحسب النوع، والسيرفر يحكم على الوقت: ما مضى
/// خلال 24 ساعة من نهايته، والقادم حتى 60 يوماً.
class AttendanceRequestDraft extends Equatable {
  const AttendanceRequestDraft({
    required this.type,
    required this.reasonCode,
    this.punchTime,
    this.punchType,
    this.fromTime,
    this.toTime,
    this.date,
    this.endDate,
    this.minutes,
    this.note,
  });

  final AttendanceRequestType type;
  final String reasonCode;

  /// تصحيح: وقت البصمة المنسية (UTC)
  final DateTime? punchTime;

  /// `check_in` أو `check_out`
  final String? punchType;

  /// إذن أو مأمورية بالساعات (UTC)
  final DateTime? fromTime;
  final DateTime? toTime;

  /// مأمورية بالأيام أو إضافي: يوم الشركة
  final DateTime? date;
  final DateTime? endDate;

  /// دقائق الإضافي المطلوبة
  final int? minutes;
  final String? note;

  @override
  List<Object?> get props => [
    type,
    reasonCode,
    punchTime,
    punchType,
    fromTime,
    toTime,
    date,
    endDate,
    minutes,
    note,
  ];
}
