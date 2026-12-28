import 'package:get_it/get_it.dart';

import 'data/transfers_repository_impl.dart';
import 'domain/stock_transfer.dart';

void registerTransfersModule(GetIt getIt) {
  getIt.registerLazySingleton<TransfersRepository>(
    () => TransfersRepositoryImpl(getIt()),
  );
}
