import 'package:get_it/get_it.dart';

import 'data/team_attendance_repository_impl.dart';
import 'domain/team_day.dart';

void registerTeamAttendanceModule(GetIt getIt) {
  getIt.registerLazySingleton<TeamAttendanceRepository>(
    () => TeamAttendanceRepositoryImpl(getIt()),
  );
}
