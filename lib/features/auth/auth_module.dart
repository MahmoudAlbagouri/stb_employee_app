import 'package:get_it/get_it.dart';

import 'data/auth_repository_impl.dart';
import 'domain/auth_repository.dart';
import 'presentation/bloc/auth_bloc.dart';

void registerAuthModule(GetIt getIt) {
  getIt
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(getIt(), getIt(), getIt()),
    )
    ..registerFactory(() => AuthBloc(getIt(), getIt()));
}
