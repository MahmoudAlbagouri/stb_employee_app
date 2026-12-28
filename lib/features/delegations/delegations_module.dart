import 'package:get_it/get_it.dart';

import 'data/delegations_repository_impl.dart';
import 'domain/delegations_repository.dart';

void registerDelegationsModule(GetIt getIt) {
  getIt.registerLazySingleton<DelegationsRepository>(
    () => DelegationsRepositoryImpl(getIt()),
  );
}
