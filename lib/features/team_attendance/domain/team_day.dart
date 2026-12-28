import 'package:equatable/equatable.dart';
import 'package:stb_core/utils/json.dart';

import '../../attendance/domain/attendance_status.dart';

/// حضور موظف في يوم (`DailySummaryRow` في الباك إند).
class TeamDayRow extends Equatable {
  const TeamDayRow({
    required this.name,
    required this.status,
    this.code,
    this.shiftName,
    this.checkIn,
    this.checkOut,
    this.lateMinutes = 0,
    this.note,
  });

  factory TeamDayRow.fromJson(JsonMap json) => TeamDayRow(
    // بصمة لرقم جهاز غير مربوط بموظف: كودها هو ما يُعرف عنها
    name: json.strOrNull('employeeName') ?? 'رقم ${json.str('employeeCode')}',
    code: json.strOrNull('employeeCode'),
    shiftName: json.strOrNull('shiftName'),
    checkIn: json.instant('firstPunch'),
    checkOut: json.instant('lastPunch'),
    lateMinutes: json.integer('lateMinutes'),
    status: AttendanceStatus.parse(json.strOrNull('status')),
    note: json.strOrNull('leaveReason') ?? json.strOrNull('holidayName'),
  );

  final String name;
  final String? code;
  final String? shiftName;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int lateMinutes;
  final AttendanceStatus status;

  /// سبب الإجازة أو اسم العطلة
  final String? note;

  TeamDayGroup get group => switch (status) {
    AttendanceStatus.absent => TeamDayGroup.absent,
    AttendanceStatus.onLeave => TeamDayGroup.onLeave,
    AttendanceStatus.offDay ||
    AttendanceStatus.holiday ||
    AttendanceStatus.notEmployed => TeamDayGroup.off,
    _ => lateMinutes > 0 ? TeamDayGroup.late : TeamDayGroup.present,
  };

  @override
  List<Object?> get props => [
    name,
    code,
    shiftName,
    checkIn,
    checkOut,
    lateMinutes,
    status,
    note,
  ];
}

enum TeamDayGroup {
  present('حضر'),
  late('متأخر'),
  absent('غائب'),
  onLeave('إجازة'),
  off('راحة');

  const TeamDayGroup(this.label);

  final String label;
}

abstract interface class TeamAttendanceRepository {
  Future<List<TeamDayRow>> day(DateTime date);
}
