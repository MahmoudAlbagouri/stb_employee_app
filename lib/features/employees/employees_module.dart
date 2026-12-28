import 'package:get_it/get_it.dart';

import 'data/employees_repository_impl.dart';
import 'domain/employee_ref.dart';

void registerEmployeesModule(GetIt getIt) {
  getIt.registerLazySingleton<EmployeesRepository>(
    () => EmployeesRepositoryImpl(getIt()),
  );
}
