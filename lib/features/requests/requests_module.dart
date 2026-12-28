import 'package:get_it/get_it.dart';

import 'data/requests_repository_impl.dart';
import 'domain/requests_repository.dart';

void registerRequestsModule(GetIt getIt) {
  getIt.registerLazySingleton<RequestsRepository>(
    () => RequestsRepositoryImpl(getIt()),
  );
}
