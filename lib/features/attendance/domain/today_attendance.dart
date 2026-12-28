import 'package:equatable/equatable.dart';

import 'attendance_status.dart';

/// وردية اليوم كما سرت (موعد يوم قصير أو رمضان أو فترتين يصل كما هو).
class ShiftInfo extends Equatable {
  const ShiftInfo({
    required this.name,
    required this.startTime,
    required this.endTime,
    this.secondStart,
    this.secondEnd,
    this.times,
  });

  final String name;

  /// `HH:mm` بتوقيت الشركة
  final String startTime;
  final String endTime;

  /// الفترة الثانية لوردية مقسومة
  final String? secondStart;
  final String? secondEnd;

  /// نص الموعد من السيرفر: `08:00-16:00` أو `08:00-12:00 / 16:00-20:00`
  final String? times;

  /// ما يُعرض: نص السيرفر إن وصل، وإلا الفترتان كما هما
  String get label =>
      times ??
      [
        '$startTime - $endTime',
        if (secondStart != null && secondEnd != null)
          '$secondStart - $secondEnd',
      ].join(' / ');

  @override
  List<Object?> get props => [
    name,
    startTime,
    endTime,
    secondStart,
    secondEnd,
    times,
  ];
}

/// صورة الموظف مع بصمة الجوال كما قررتها الشركة.
enum SelfieMode {
  off,
  optional,
  required;

  static SelfieMode parse(String? value) => switch (value) {
    'optional' => optional,
    'required' => required,
    _ => off,
  };
}

/// هل يستطيع الموظف البصمة من جواله الآن، ولماذا لا؟ الحكم من السيرفر.
class MobilePunchPolicy extends Equatable {
  const MobilePunchPolicy({
    required this.allowed,
    this.blockedReason,
    this.branchName,
    this.selfie = SelfieMode.off,
  });

  final bool allowed;

  /// سبب عربي يُعرض كما هو
  final String? blockedReason;
  final String? branchName;

  /// تُلتقط صورة الموظف قبل البصمة إلا إن كانت `off`
  final SelfieMode selfie;

  @override
  List<Object?> get props => [allowed, blockedReason, branchName, selfie];
}

/// حضور اليوم كما يراه الموظف.
class TodayAttendance extends Equatable {
  const TodayAttendance({
    required this.date,
    required this.status,
    required this.minutes,
    required this.lateMinutes,
    required this.punches,
    required this.mobilePunch,
    this.checkIn,
    this.checkOut,
    this.shift,
    this.holidayName,
  });

  final DateTime date;
  final AttendanceStatus status;
  final DateTime? checkIn;
  final DateTime? checkOut;
  final int minutes;
  final int lateMinutes;
  final ShiftInfo? shift;
  final String? holidayName;
  final List<DateTime> punches;
  final MobilePunchPolicy mobilePunch;

  bool get hasCheckedIn => checkIn != null;

  @override
  List<Object?> get props => [
    date,
    status,
    checkIn,
    checkOut,
    minutes,
    lateMinutes,
    shift,
    holidayName,
    punches,
    mobilePunch,
  ];
}
