import 'package:get_it/get_it.dart';

import 'data/custody_repository_impl.dart';
import 'domain/custody_repository.dart';

void registerCustodyModule(GetIt getIt) {
  getIt.registerLazySingleton<CustodyRepository>(
    () => CustodyRepositoryImpl(getIt()),
  );
}
