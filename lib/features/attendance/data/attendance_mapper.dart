import 'package:stb_core/utils/json.dart';

import '../domain/attendance_status.dart';
import '../domain/month_report.dart';
import '../domain/today_attendance.dart';

/// اليوم يُقاس بأول بصمة وآخرها، فالبصمة الواحدة تصل حضوراً وانصرافاً معاً:
/// لا انصراف حتى تأتي بصمة ثانية.
DateTime? _checkOut(JsonMap json) {
  final checkOut = json.instant('checkOut');
  return checkOut == json.instant('checkIn') ? null : checkOut;
}

/// أوقات الوردية تصل `09:00:00`.
String _hourMinute(String time) =>
    time.length > 5 ? time.substring(0, 5) : time;

String? _optionalTime(String? time) => time == null ? null : _hourMinute(time);

TodayAttendance todayFromJson(JsonMap json) {
  final shift = json.mapOrNull('shift');
  final policy = json.obj('mobilePunch');
  return TodayAttendance(
    date: json.day('date') ?? DateTime.now().toUtc(),
    status: AttendanceStatus.parse(json.strOrNull('status')),
    checkIn: json.instant('checkIn'),
    checkOut: _checkOut(json),
    minutes: json.integer('minutes'),
    lateMinutes: json.integer('lateMinutes'),
    holidayName: json.strOrNull('holidayName'),
    shift: shift == null
        ? null
        : ShiftInfo(
            name: shift.str('name'),
            startTime: _hourMinute(shift.str('startTime')),
            endTime: _hourMinute(shift.str('endTime')),
            secondStart: _optionalTime(shift.strOrNull('secondStart')),
            secondEnd: _optionalTime(shift.strOrNull('secondEnd')),
            times: shift.strOrNull('times'),
          ),
    punches: json
        .strList('punches')
        .map(DateTime.parse)
        .map((punch) => punch.toUtc())
        .toList(),
    mobilePunch: MobilePunchPolicy(
      allowed: policy.flag('allowed'),
      blockedReason: policy.strOrNull('blockedReason'),
      branchName: policy.strOrNull('branchName'),
      selfie: SelfieMode.parse(policy.strOrNull('selfie')),
    ),
  );
}

MonthReport monthFromJson(JsonMap json) => MonthReport(
  month: json.integer('month'),
  year: json.integer('year'),
  workingDays: json.integer('workingDays'),
  presentDays: json.integer('presentDays'),
  absentDays: json.integer('absentDays'),
  leaveDays: json.integer('leaveDays'),
  totalLateMinutes: json.integer('totalLateMinutes'),
  totalOvertimeMinutes: json.integer('totalOvertimeMinutes'),
  days: json
      .mapList('dailyBreakdown')
      .map(_dayFromJson)
      .toList()
      .reversed
      .toList(),
);

AttendanceDay _dayFromJson(JsonMap json) => AttendanceDay(
  date: json.day('date') ?? DateTime.now().toUtc(),
  status: AttendanceStatus.parse(json.strOrNull('status')),
  checkIn: json.instant('checkIn'),
  checkOut: _checkOut(json),
  minutes: json.integer('minutes'),
  lateMinutes: json.integer('lateMinutes'),
  overtimeMinutes: json.integer('overtimeMinutes'),
  note: json.strOrNull('holidayName') ?? json.strOrNull('leaveReason'),
);
