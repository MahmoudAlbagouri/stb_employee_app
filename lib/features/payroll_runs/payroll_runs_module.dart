import 'package:get_it/get_it.dart';

import 'data/payroll_runs_repository_impl.dart';
import 'domain/payroll_run.dart';

void registerPayrollRunsModule(GetIt getIt) {
  getIt.registerLazySingleton<PayrollRunsRepository>(
    () => PayrollRunsRepositoryImpl(getIt()),
  );
}
