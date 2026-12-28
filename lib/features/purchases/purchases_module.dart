import 'package:get_it/get_it.dart';

import 'data/purchases_repository_impl.dart';
import 'domain/purchase_draft.dart';

void registerPurchasesModule(GetIt getIt) {
  getIt.registerLazySingleton<PurchasesRepository>(
    () => PurchasesRepositoryImpl(getIt()),
  );
}
