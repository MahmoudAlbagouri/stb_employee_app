import '../../../core/device/location_service.dart';
import 'month_report.dart';
import 'today_attendance.dart';

abstract interface class AttendanceRepository {
  Future<TodayAttendance> today();

  Future<MonthReport> month({required int month, required int year});

  /// يسجّل بصمة من الجوال ويعيد حضور اليوم بعدها. `selfieFileId`: صورة
  /// رُفعت للتو (تصنيف attendance) إن طلبتها الشركة.
  Future<TodayAttendance> punch(
    DeviceLocation location, {
    String? selfieFileId,
  });
}
