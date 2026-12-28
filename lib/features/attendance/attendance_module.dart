import 'package:get_it/get_it.dart';

import '../../core/device/location_service.dart';
import 'data/attendance_repository_impl.dart';
import 'domain/attendance_repository.dart';
import 'presentation/bloc/punch_bloc.dart';
import 'presentation/cubit/attendance_cubits.dart';

void registerAttendanceModule(GetIt getIt) {
  getIt
    ..registerLazySingleton<LocationService>(GeolocatorLocationService.new)
    ..registerLazySingleton<AttendanceRepository>(
      () => AttendanceRepositoryImpl(getIt(), getIt()),
    )
    ..registerFactory(() => TodayAttendanceCubit(getIt()))
    ..registerFactory(() => AttendanceMonthCubit(getIt()))
    ..registerFactory(() => PunchBloc(getIt(), getIt(), getIt()));
}
