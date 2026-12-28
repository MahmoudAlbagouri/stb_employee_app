import 'package:get_it/get_it.dart';

import 'data/dashboard_repository_impl.dart';
import 'domain/dashboard_repository.dart';
import 'presentation/cubit/dashboard_cubit.dart';

void registerDashboardModule(GetIt getIt) {
  getIt
    ..registerLazySingleton<DashboardRepository>(
      () => DashboardRepositoryImpl(getIt()),
    )
    ..registerFactory(() => DashboardCubit(getIt()));
}
