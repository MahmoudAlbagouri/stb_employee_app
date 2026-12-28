import 'package:get_it/get_it.dart';

import 'data/payslips_repository_impl.dart';
import 'domain/payslips_repository.dart';

void registerPayslipsModule(GetIt getIt) {
  getIt.registerLazySingleton<PayslipsRepository>(
    () => PayslipsRepositoryImpl(getIt()),
  );
}
