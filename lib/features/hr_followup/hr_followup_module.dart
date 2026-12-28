import 'package:get_it/get_it.dart';

import 'data/hr_followup_repository_impl.dart';
import 'domain/hr_followup.dart';

void registerHrFollowupModule(GetIt getIt) {
  getIt.registerLazySingleton<HrFollowupRepository>(
    () => HrFollowupRepositoryImpl(getIt()),
  );
}
