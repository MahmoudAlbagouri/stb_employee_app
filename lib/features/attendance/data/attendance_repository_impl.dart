import 'package:stb_core/network/api_client.dart';

import '../../../core/device/device_identity.dart';
import '../../../core/device/location_service.dart';
import '../domain/attendance_repository.dart';
import '../domain/month_report.dart';
import '../domain/today_attendance.dart';
import 'attendance_mapper.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  const AttendanceRepositoryImpl(this._api, this._device);

  final ApiClient _api;
  final DeviceIdentity _device;

  @override
  Future<TodayAttendance> today() async =>
      todayFromJson(await _api.getMap('/attendance/me/today'));

  @override
  Future<MonthReport> month({required int month, required int year}) async =>
      monthFromJson(
        await _api.getMap(
          '/attendance/me/month',
          query: {'month': month, 'year': year},
        ),
      );

  @override
  Future<TodayAttendance> punch(
    DeviceLocation location, {
    String? selfieFileId,
  }) async {
    final body = await _api.postMap(
      '/attendance/me/punch',
      body: {
        'latitude': location.latitude,
        'longitude': location.longitude,
        'accuracy': location.accuracy,
        'isMocked': location.isMocked,
        'deviceId': await _device.id(),
        'deviceName': await _device.name(),
        'selfieFileId': ?selfieFileId,
      },
    );
    return todayFromJson(body);
  }
}
