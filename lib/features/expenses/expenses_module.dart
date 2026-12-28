import 'package:get_it/get_it.dart';

import 'data/expenses_repository_impl.dart';
import 'domain/expense.dart';

void registerExpensesModule(GetIt getIt) {
  getIt.registerLazySingleton<ExpensesRepository>(
    () => ExpensesRepositoryImpl(getIt()),
  );
}
