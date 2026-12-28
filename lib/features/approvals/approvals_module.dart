import 'package:get_it/get_it.dart';

import 'data/approvals_repository_impl.dart';
import 'domain/approvals_repository.dart';

void registerApprovalsModule(GetIt getIt) {
  getIt.registerLazySingleton<ApprovalsRepository>(
    () => ApprovalsRepositoryImpl(getIt(), getIt()),
  );
}
