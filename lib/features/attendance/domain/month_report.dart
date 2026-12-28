import 'package:equatable/equatable.dart';

import 'attendance_status.dart';

class AttendanceDay extends Equatable {
  const AttendanceDay({
    required this.date,
    required this.status,
    required this.minutes,
    required this.lateMinutes,
    required this.overtimeMinutes,
    this.checkIn,
    this.checkOut,
    this.note,
  });

  final DateTime date;
  final AttendanceStatus status;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int minutes;
  final int lateMinutes;
  final int overtimeMinutes;

  /// اسم العطلة أو نوع الإجازة
  final String? note;

  @override
  List<Object?> get props => [
    date,
    status,
    checkIn,
    checkOut,
    minutes,
    lateMinutes,
    overtimeMinutes,
    note,
  ];
}

/// تقرير شهر الموظف، بنفس أرقام المسير.
class MonthReport extends Equatable {
  const MonthReport({
    required this.month,
    required this.year,
    required this.workingDays,
    required this.presentDays,
    required this.absentDays,
    required this.leaveDays,
    required this.totalLateMinutes,
    required this.totalOvertimeMinutes,
    required this.days,
  });

  final int month;
  final int year;
  final int workingDays;
  final int presentDays;
  final int absentDays;
  final int leaveDays;
  final int totalLateMinutes;
  final int totalOvertimeMinutes;

  /// من الأحدث للأقدم
  final List<AttendanceDay> days;

  @override
  List<Object?> get props => [
    month,
    year,
    workingDays,
    presentDays,
    absentDays,
    leaveDays,
    totalLateMinutes,
    totalOvertimeMinutes,
    days,
  ];
}
