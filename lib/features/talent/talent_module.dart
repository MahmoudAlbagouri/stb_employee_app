import 'package:get_it/get_it.dart';

import 'data/talent_repository_impl.dart';
import 'domain/talent_repository.dart';

void registerTalentModule(GetIt getIt) {
  getIt.registerLazySingleton<TalentRepository>(
    () => TalentRepositoryImpl(getIt()),
  );
}
