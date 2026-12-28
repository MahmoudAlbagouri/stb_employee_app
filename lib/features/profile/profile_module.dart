import 'package:get_it/get_it.dart';

import 'data/profile_repository_impl.dart';
import 'domain/profile_repository.dart';
import 'presentation/cubit/profile_cubit.dart';

void registerProfileModule(GetIt getIt) {
  getIt
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(getIt()),
    )
    ..registerFactory(() => ProfileCubit(getIt()));
}
