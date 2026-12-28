import 'package:stb_core/state/resource_cubit.dart';

import '../../domain/attendance_repository.dart';
import '../../domain/month_report.dart';
import '../../domain/today_attendance.dart';

class TodayAttendanceCubit extends ResourceCubit<TodayAttendance> {
  TodayAttendanceCubit(AttendanceRepository repository)
    : super(repository.today);
}

/// الشهر المعروض في سجل الحضور.
class MonthCursor {
  MonthCursor(DateTime now) : month = now.month, year = now.year;

  int month;
  int year;

  bool get isCurrent {
    final now = DateTime.now();
    return month == now.month && year == now.year;
  }

  void shift(int delta) {
    final moved = DateTime(year, month + delta);
    month = moved.month;
    year = moved.year;
  }
}

class AttendanceMonthCubit extends ResourceCubit<MonthReport> {
  factory AttendanceMonthCubit(AttendanceRepository repository) =>
      AttendanceMonthCubit._(repository, MonthCursor(DateTime.now()));

  AttendanceMonthCubit._(AttendanceRepository repository, this.cursor)
    : super(() => repository.month(month: cursor.month, year: cursor.year));

  final MonthCursor cursor;

  Future<void> previousMonth() {
    cursor.shift(-1);
    return load();
  }

  Future<void> nextMonth() {
    if (cursor.isCurrent) return Future.value();
    cursor.shift(1);
    return load();
  }
}
