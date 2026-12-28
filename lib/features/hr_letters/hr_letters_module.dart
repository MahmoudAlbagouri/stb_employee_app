import 'package:get_it/get_it.dart';

import 'data/hr_letters_repository_impl.dart';
import 'domain/hr_letters_repository.dart';

void registerHrLettersModule(GetIt getIt) {
  getIt.registerLazySingleton<HrLettersRepository>(
    () => HrLettersRepositoryImpl(getIt()),
  );
}
